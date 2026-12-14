#!/usr/bin/python3 -I
"""AirPi Receiver – web status and control (http://<pi>/).

No dependencies outside Debian (python3-dbus). Runs as the unprivileged user `airpi`.
State sources:
  AirPlay   – shairport-sync metadata pipe (/run/airpi/shairport-metadata)
  Spotify   – /run/raspotify/state.json (librespot --onevent hook)
  Bluetooth – BlueZ over D-Bus (devices, AVRCP MediaPlayer1), bluealsa (volume)
"""
import base64, glob, ipaddress, json, math, os, re, select, socket, subprocess, sys, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

sys.path.insert(0, "/usr/local/lib/airpi")
from common import FEATURE_UNITS, features  # noqa: E402
from i18n import tr  # noqa: E402

PORT = int(os.environ.get("PORT", "80"))
WEB_DIR = os.path.dirname(os.path.abspath(__file__))
META_PIPE = "/run/airpi/shairport-metadata"
SPOTIFY_STATE = "/run/raspotify/state.json"
BT_HIDDEN_FLAG = "/var/lib/airpi/web/bt-hidden"      # the only place the web page may write to
SETTINGS = "/var/lib/airpi/settings.json"
CARD = "Headphones"
LINKS_FILE = "/opt/airpi/links.json"
VERSION_FILE = "/opt/airpi/VERSION"
FEAT = features()                     # components chosen during installation
# "Restart audio": only the components that are installed (in this order)
AUDIO_RESTART = [u for u in ("nqptp", "shairport-sync", "raspotify", "bluealsa", "bluealsa-aplay")
                 if any(u in FEATURE_UNITS[k] for k in FEAT if FEAT[k])]
UNITS = {k: (FEATURE_UNITS[k] if FEAT[k] else []) for k in FEAT}
UNITS.update(wifi=["airpi-wifi-watchdog"], arbiter=["airpi-arbiter"])

def _load_json(path, default):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except Exception:
        return default


LINKS = _load_json(LINKS_FILE, {})          # {"repo": ..., "support": ...} – shown in the web UI footer
try:
    VERSION = open(VERSION_FILE).read().strip()
except OSError:
    VERSION = "dev"

lock = threading.Lock()
settings_lock = threading.Lock()
airplay = {"state": "idle"}


def run(cmd, timeout=5):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout).stdout
    except Exception:
        return ""


# ---------------------------------------------------------------- AirPlay metadata
ITEM = re.compile(rb"<item><type>([0-9a-f]{8})</type><code>([0-9a-f]{8})</code><length>(\d+)</length>"
                  rb"(?:\s*<data encoding=\"base64\">\s*([^<]*)</data>)?\s*</item>", re.S)


def _meta(t, c, data):
    txt = data.decode("utf-8", "replace")
    with lock:
        if t == "core":
            key = {"minm": "title", "asar": "artist", "asal": "album"}.get(c)
            if key:
                airplay[key] = txt
        elif t == "ssnc":
            if c in ("pbeg", "prsm", "pres"):
                airplay["state"] = "playing"
            elif c in ("paus", "pfls"):
                if airplay.get("state") == "playing":
                    airplay["state"] = "paused"
            elif c in ("pend", "aend"):
                airplay.update(state="idle", title="", artist="", album="", client="", dacp_id="", active_remote="",
                               client_ip="")
            elif c == "clip":                      # sender's IP address
                airplay["client_ip"] = _norm_ip(txt)
                return
            elif c == "snam":
                airplay["client"] = txt
            elif c == "daid":                      # sender's DACP ID (remote control)
                airplay["dacp_id"] = txt.strip()
                return
            elif c == "acre":                      # Active-Remote token
                airplay["active_remote"] = txt.strip()
                return
            elif c == "pvol":
                try:
                    v = float(txt.split(",")[0])
                    airplay["volume"] = 0 if v <= -144 else round((v + 30) / 30 * 100)
                except ValueError:
                    pass
            else:
                return
        else:
            return
        airplay["ts"] = time.time()


def meta_reader():
    """Reads the shairport-sync metadata pipe; retries if it does not exist yet."""
    while True:
        try:
            fd = os.open(META_PIPE, os.O_RDONLY | os.O_NONBLOCK)
        except OSError:
            time.sleep(5)
            continue
        buf = b""
        try:
            while True:
                r, _, _ = select.select([fd], [], [], 30)
                if not r:
                    continue
                chunk = os.read(fd, 65536)
                if not chunk:          # writer closed the pipe – wait and continue
                    time.sleep(0.5)
                    continue
                buf += chunk
                while True:
                    m = ITEM.search(buf)
                    if not m:
                        break
                    buf = buf[m.end():]
                    try:
                        data = base64.b64decode(m.group(4)) if m.group(4) else b""
                        _meta(bytes.fromhex(m.group(1).decode()).decode("latin-1"),
                              bytes.fromhex(m.group(2).decode()).decode("latin-1"), data)
                    except Exception:
                        pass
                if len(buf) > 2_000_000:   # cover art etc. – drop it
                    buf = buf[-65536:]
        except Exception:
            time.sleep(2)
        finally:
            os.close(fd)


# ---------------------------------------------------------------- Spotify
def spotify_state():
    try:
        with open(SPOTIFY_STATE) as f:
            s = json.load(f)
    except Exception:
        return {"state": "idle"}
    s.setdefault("state", "idle")
    return s


# ---------------------------------------------------------------- Bluetooth (D-Bus)
_bus = None


def _dbus():
    global _bus
    import dbus
    if _bus is None:
        _bus = dbus.SystemBus()
    return _bus


def bt_objects():
    import dbus
    try:
        om = dbus.Interface(_dbus().get_object("org.bluez", "/"), "org.freedesktop.DBus.ObjectManager")
        return om.GetManagedObjects()
    except Exception:
        global _bus
        _bus = None
        return {}


def bt_state():
    objs = bt_objects()
    out = {"visible": not os.path.exists(BT_HIDDEN_FLAG), "powered": False, "devices": [],
           "state": "idle", "title": "", "artist": "", "album": "", "client": ""}
    players = {}
    for path, ifs in objs.items():
        if "org.bluez.Adapter1" in ifs:
            a = ifs["org.bluez.Adapter1"]
            out["powered"] = bool(a.get("Powered"))
            out["discoverable"] = bool(a.get("Discoverable"))
        if "org.bluez.MediaPlayer1" in ifs:
            players[str(path).rsplit("/", 1)[0]] = (str(path), ifs["org.bluez.MediaPlayer1"])
    for path, ifs in objs.items():
        d = ifs.get("org.bluez.Device1")
        if not d or not d.get("Paired"):
            continue
        dev = {"name": str(d.get("Alias", d.get("Name", "?"))), "connected": bool(d.get("Connected")),
               "address": str(d.get("Address", ""))}
        p = players.get(str(path))
        if dev["connected"] and p:
            st = str(p[1].get("Status", ""))
            dev["player"] = st
            tr = p[1].get("Track", {})
            if st in ("playing", "paused") and out["state"] != "playing":
                out.update(state=st, client=dev["name"], title=str(tr.get("Title", "")),
                           artist=str(tr.get("Artist", "")), album=str(tr.get("Album", "")))
        out["devices"].append(dev)
    out["devices"].sort(key=lambda x: (not x["connected"], x["name"].lower()))
    return out


# ---------------------------------------------------------------- per-source volume
def bt_volume():
    """Volume of the connected Bluetooth phone (AVRCP absolute, 0–127) via bluealsa -> {path, percent} or None."""
    for path in run(["bluealsa-cli", "-q", "list-pcms"]).split():
        if path.endswith("/a2dpsnk/source"):
            nums = [int(x) for x in re.findall(r"\d+", run(["bluealsa-cli", "-q", "volume", path]))]
            if nums:
                return {"path": path, "percent": round(nums[0] * 100 / 127)}
    return None


def bt_set_volume(pct):
    v = bt_volume()
    if not v:
        return {"ok": False, "error": "no Bluetooth phone connected"}
    raw = round(max(0, min(100, int(pct))) * 127 / 100)
    r = subprocess.run(["bluealsa-cli", "volume", v["path"], str(raw)], capture_output=True, text=True, timeout=5)
    return {"ok": r.returncode == 0, "error": r.stderr.strip()[-200:]}


_dacp_cache = {}


def _norm_ip(a):
    """'[fe80::1%wlan0]' / '::ffff:192.0.2.5' / '192.0.2.5' -> comparable address string ('' if not an IP)."""
    a = a.strip().strip("[]").split("%")[0]
    try:
        ip = ipaddress.ip_address(a)
    except ValueError:
        return ""
    return str(getattr(ip, "ipv4_mapped", None) or ip)


def _dacp_addr(dacp_id, client_ip):
    """Finds the AirPlay sender's remote control service (mDNS _dacp._tcp "iTunes_Ctrl_<ID>").
    Only an address of the sender that is actually playing (client_ip) is accepted – any device
    on the network could announce a service with that name."""
    key = (dacp_id, client_ip)
    hit = _dacp_cache.get(key)
    if hit and time.time() - hit[2] < 300:
        return hit[:2]
    name = f"iTunes_Ctrl_{dacp_id}"
    best = None
    for line in run(["avahi-browse", "-rptk", "_dacp._tcp"], timeout=6).splitlines():
        f = line.split(";")
        if len(f) > 8 and f[0] == "=" and f[3] == name and client_ip and _norm_ip(f[7]) == client_ip:
            addr = f[7] if f[2] == "IPv4" else (f"[{f[7]}%{f[1]}]" if f[7].startswith("fe80") else f"[{f[7]}]")
            best = (addr, int(f[8]))
            break
    if best:
        _dacp_cache[key] = (*best, time.time())
    return best


def airplay_set_volume(pct):
    import urllib.request
    with lock:
        did, acre, client_ip = airplay.get("dacp_id"), airplay.get("active_remote"), airplay.get("client_ip", "")
    if not did or not acre:
        return {"ok": False, "error": "the AirPlay sender does not allow remote control"}
    addr = _dacp_addr(did, client_ip)
    if not addr:
        return {"ok": False, "error": "the sender's remote control was not found on the network"}
    pct = max(0, min(100, int(pct)))
    db = -144.0 if pct == 0 else -30.0 + 30.0 * pct / 100
    req = urllib.request.Request(f"http://{addr[0]}:{addr[1]}/ctrl-int/1/setproperty?dmcp.device-volume={db:.2f}",
                                 headers={"Active-Remote": acre})

    class NoRedirect(urllib.request.HTTPRedirectHandler):
        def redirect_request(self, *a, **k):
            return None
    try:
        with urllib.request.build_opener(NoRedirect).open(req, timeout=3) as r:
            ok = 200 <= r.status < 300
    except Exception as e:
        _dacp_cache.pop((did, client_ip), None)
        return {"ok": False, "error": f"the sender refused: {e}"[:200]}
    if ok:
        with lock:
            airplay["volume"] = pct
    return {"ok": ok}


_test_proc = None


def sound_test():
    """Short speaker test: voice "Front Left" / "Front Right" on the jack (at the current volume)."""
    global _test_proc
    if _test_proc and _test_proc.poll() is None:
        return {"ok": False, "error": "test already playing"}
    _test_proc = subprocess.Popen(["timeout", "20", "speaker-test", "-D", "jack", "-c", "2", "-t", "wav", "-l", "1"],
                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    threading.Thread(target=_test_proc.wait, daemon=True).start()
    return {"ok": True}


def bt_control(action):
    import dbus
    for path, ifs in bt_objects().items():
        if "org.bluez.MediaPlayer1" in ifs:
            dev = _dbus().get_object("org.bluez", str(path).rsplit("/", 1)[0])
            props = dbus.Interface(dev, "org.freedesktop.DBus.Properties")
            if props.Get("org.bluez.Device1", "Connected"):
                pl = dbus.Interface(_dbus().get_object("org.bluez", path), "org.bluez.MediaPlayer1")
                {"play": pl.Play, "pause": pl.Pause, "next": pl.Next, "previous": pl.Previous}[action]()
                return True
    return False


def bt_set_visible(visible):
    import dbus
    if visible:
        try:
            os.remove(BT_HIDDEN_FLAG)
        except FileNotFoundError:
            pass
    else:
        open(BT_HIDDEN_FLAG, "w").close()
    for path, ifs in bt_objects().items():
        if "org.bluez.Adapter1" in ifs:
            p = dbus.Interface(_dbus().get_object("org.bluez", path), "org.freedesktop.DBus.Properties")
            p.Set("org.bluez.Adapter1", "Pairable", dbus.Boolean(visible))
            p.Set("org.bluez.Adapter1", "Discoverable", dbus.Boolean(visible))


# ---------------------------------------------------------------- settings
def restart_audio():
    for u in AUDIO_RESTART:
        subprocess.run(["sudo", "-n", "/usr/bin/systemctl", "restart", u],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=60)


def settings_get():
    try:
        with open(SETTINGS, encoding="utf-8") as f:
            return json.load(f)
    except Exception:
        return {}


def settings_save(changes):
    """Passes the changes to the root helper, which validates them, saves settings.json and applies them.
    Nothing is written if anything is invalid."""
    if not isinstance(changes, dict):
        return {"ok": False, "errors": {"_": "bad format"}}
    with settings_lock:
        r = subprocess.run(["sudo", "-n", "/usr/local/sbin/airpi-apply", "--changes-stdin"], input=json.dumps(changes),
                           capture_output=True, text=True, timeout=180)
        try:
            return json.loads(r.stdout.strip().splitlines()[-1])
        except Exception:
            return {"ok": False, "errors": {"_": (r.stderr or r.stdout or "airpi-apply failed").strip()[-300:]}}


# ---------------------------------------------------------------- master volume (mixer PCM)
def vol_get():
    out = run(["amixer", "-c", CARD, "sget", "PCM"])
    m = re.search(r"\[(-?\d+(?:\.\d+)?)dB\]\s*\[(on|off)\]", out)
    if not m:
        return {"percent": None, "db": None, "muted": None}
    db, on = float(m.group(1)), m.group(2) == "on"
    pct = 0 if not on else max(0, min(100, round(100 * 10 ** (min(db, 0.0) / 40))))
    return {"percent": pct, "db": db, "muted": not on}


_store_timer = None


def vol_set(pct):
    global _store_timer
    lim = int(settings_get().get("volume_limit", 100))
    pct = max(0, min(lim, int(pct)))
    if pct == 0:
        run(["amixer", "-q", "-c", CARD, "sset", "PCM", "mute"])
    else:
        db = 40 * math.log10(pct / 100)          # 100 % = 0 dB, 50 % = −12 dB, 10 % = −40 dB
        run(["amixer", "-q", "-c", CARD, "sset", "PCM", "--", "%.2fdB" % db, "unmute"])
    if _store_timer:
        _store_timer.cancel()
    _store_timer = threading.Timer(8, lambda: run(["sudo", "-n", "/usr/sbin/alsactl", "store"]))
    _store_timer.daemon = True
    _store_timer.start()
    return vol_get()


# ---------------------------------------------------------------- system
# keys are translated by the web UI
THROTTLE_BITS = {0: "undervoltage", 1: "freq_capped", 2: "throttled", 3: "temp_limit"}

# ---- undervoltage monitor (a Pi cannot measure input V/A – there is only an alarm below ~4.63 V)
power = {"uv_now": False, "events": [], "count": 0, "seconds": 0.0, "since": time.time(), "before_start": False}


def _uv_alarm_path():
    for d in glob.glob("/sys/class/hwmon/hwmon*"):
        try:
            if open(d + "/name").read().strip() == "rpi_volt":
                return d + "/in0_lcrit_alarm"
        except OSError:
            pass
    return None


def power_monitor():
    path = _uv_alarm_path()
    t = run(["vcgencmd", "get_throttled"])
    try:
        power["before_start"] = bool(int(t.strip().split("=")[1], 16) & 0x10000)
    except Exception:
        pass
    start = None
    while True:
        try:
            uv = open(path).read().strip() == "1" if path else False
        except OSError:
            uv = False
        now = time.time()
        with lock:
            if uv and start is None:
                start = now
                power["count"] += 1
                power["events"].append({"start": now, "end": None})
                power["events"] = power["events"][-20:]
            elif not uv and start is not None:
                power["seconds"] += now - start
                power["events"][-1]["end"] = now
                start = None
            power["uv_now"] = uv
        time.sleep(1)


def _vc_float(cmd, rx):
    m = re.search(rx, run(cmd))
    return float(m.group(1)) if m else None


def system_state():
    s = {}
    link = run(["iw", "dev", "wlan0", "link"])
    m = re.search(r"SSID: (.+)", link)
    s["wifi"] = {
        "connected": bool(m),
        "ssid": m.group(1).strip() if m else "",
        "signal": int(re.search(r"signal: (-?\d+)", link).group(1)) if "signal:" in link else None,
        "bitrate": (re.search(r"tx bitrate: ([\d.]+)", link) or [None, None])[1],
        "freq": (re.search(r"freq: ([\d.]+)", link) or [None, None])[1],
    }
    t = run(["vcgencmd", "get_throttled"])
    try:
        v = int(t.strip().split("=")[1], 16)
        with lock:
            pw = {k: (list(v2) if k == "events" else v2) for k, v2 in power.items()}
        s["power"] = {"raw": hex(v),
                      "now": [n for b, n in THROTTLE_BITS.items() if v & (1 << b)],
                      "since_boot": [n for b, n in THROTTLE_BITS.items() if v & (1 << (b + 16))],
                      "uv_now": pw["uv_now"], "uv_count": pw["count"], "uv_seconds": round(pw["seconds"]),
                      "uv_last": pw["events"][-1]["start"] if pw["events"] else None,
                      "uv_before_monitor": pw["before_start"], "monitor_since": pw["since"],
                      "core_v": _vc_float(["vcgencmd", "measure_volts", "core"], r"volt=([\d.]+)"),
                      "sdram_v": _vc_float(["vcgencmd", "measure_volts", "sdram_p"], r"volt=([\d.]+)"),
                      "arm_mhz": round((_vc_float(["vcgencmd", "measure_clock", "arm"], r"=(\d+)") or 0) / 1e6)}
    except Exception:
        s["power"] = None
    try:
        s["temp_c"] = round(int(open("/sys/class/thermal/thermal_zone0/temp").read()) / 1000, 1)
    except Exception:
        s["temp_c"] = None
    try:
        s["uptime_s"] = int(float(open("/proc/uptime").read().split()[0]))
        mi = dict(l.split(":", 1) for l in open("/proc/meminfo"))
        s["mem_avail_mb"] = int(mi["MemAvailable"].split()[0]) // 1024
        s["mem_total_mb"] = int(mi["MemTotal"].split()[0]) // 1024
        s["load"] = float(open("/proc/loadavg").read().split()[0])
    except Exception:
        pass
    route = run(["ip", "-4", "route", "show", "default"])
    s["wired"] = bool(route.strip()) and "dev wlan0" not in route.split("\n")[0]
    s["ip"] = run(["hostname", "-I"]).split()[:1]
    s["ip"] = s["ip"][0] if s["ip"] else ""
    s["hostname"] = socket.gethostname()
    return s


def service_states():
    names = sorted({u for us in UNITS.values() for u in us})
    res = dict(zip(names, run(["systemctl", "is-active", *names]).split()))
    return {k: {u: res.get(u, "unknown") for u in us} for k, us in UNITS.items()}


def alsa_streams():
    out = []
    for st in glob.glob("/proc/asound/card*/pcm*p/sub*/status"):
        try:
            txt = open(st).read()
        except OSError:
            continue
        if "RUNNING" in txt:
            m = re.search(r"owner_pid\s*:\s*(\d+)", txt)
            try:
                out.append(open("/proc/%s/comm" % m.group(1)).read().strip())
            except Exception:
                out.append("?")
    return out


def guard_state():
    try:
        with open("/run/airpi/guard.json", encoding="utf-8") as f:
            g = json.load(f)
    except Exception:
        return None
    return {"age": round(time.time() - g.get("time", 0)), "paused": g.get("paused", False),
            "problems": [f"{k}: {v['detail']}" for k, v in g.get("checks", {}).items() if not v.get("ok")],
            "actions": g.get("actions", [])[-5:]}


def status():
    svc = service_states()
    with lock:
        ap = dict(airplay)
    sp = spotify_state()
    bt = bt_state() if FEAT["bluetooth"] else {"devices": []}
    bt["volume"] = bt_volume() if any(d["connected"] for d in bt["devices"]) else None
    ap["remote"] = bool(ap.get("dacp_id") and ap.get("active_remote"))
    for k in ("dacp_id", "active_remote", "client_ip"):
        ap.pop(k, None)
    sources = {"airplay": ap, "spotify": sp, "bluetooth": bt}
    for k in sources:
        if not FEAT[k]:
            sources[k] = {"service": "disabled", "state": "idle"}
            continue
        sources[k]["service"] = "active" if all(v == "active" for v in svc[k].values()) else \
            next((f"{u}: {v}" for u, v in svc[k].items() if v != "active"), "?")
    now = None
    for k in ("airplay", "spotify", "bluetooth"):      # what is playing now (newest)
        if sources[k].get("state") == "playing":
            cand = dict(source=k, **{f: sources[k].get(f, "") for f in ("title", "artist", "album", "client", "cover")})
            if now is None or sources[k].get("ts", 0) > now.get("_ts", 0):
                cand["_ts"] = sources[k].get("ts", 0)
                now = cand
    if now:
        now.pop("_ts", None)
    st = settings_get()
    return {"name": st.get("name", "AirPi"), "language": st.get("language", "en"), "version": VERSION, "links": LINKS, "features": FEAT,
            "volume_limit": st.get("volume_limit", 100), "now": now, "sources": sources, "volume": vol_get(),
            "system": system_state(), "guard": guard_state(), "wifi_service": svc["wifi"], "arbiter_service": svc["arbiter"], "streams": alsa_streams(),
            "time": time.time()}


# ---------------------------------------------------------------- HTTP
# suffixes that can never be registered in public DNS (mDNS, router DNS): the page may be opened as
# <hostname>.local, <hostname>.lan, <hostname>.home.arpa, … – any other name is refused (DNS rebinding)
PRIVATE_SUFFIXES = ("local", "lan", "home", "internal", "localdomain", "home.arpa")


class Handler(BaseHTTPRequestHandler):
    server_version = "AirPi"
    timeout = 15                    # a client that stops sending must not hold a thread forever

    def log_message(self, *a):
        pass

    def _send(self, code, body, ctype="application/json; charset=utf-8"):
        if not isinstance(body, bytes):
            body = json.dumps(body, ensure_ascii=False).encode()
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Frame-Options", "DENY")                        # no clickjacking
        self.send_header("Content-Security-Policy", "frame-ancestors 'none'")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(body)

    def _host_ok(self):
        """Protection against DNS rebinding: only answer requests addressed to this Pi
        (IP address, localhost, or a name whose first part is the Pi's hostname, e.g. airpi.local / airpi.lan)."""
        host = (self.headers.get("Host") or "").strip().lower()
        if not host:
            return True
        if host.startswith("["):
            host = host[1:host.find("]")]
        elif host.count(":") == 1:
            host = host.split(":")[0]
        try:
            ipaddress.ip_address(host)
            return True
        except ValueError:
            pass
        name = socket.gethostname().lower()
        return (host in ("localhost", name)
                or (host.startswith(name + ".") and any(host.endswith("." + s) for s in PRIVATE_SUFFIXES)))

    def do_GET(self):
        if not self._host_ok():
            return self._send(403, {"error": "forbidden"})
        if self.path in ("/", "/index.html"):
            with open(os.path.join(WEB_DIR, "index.html"), "rb") as f:
                return self._send(200, f.read(), "text/html; charset=utf-8")
        if self.path == "/api/status":
            return self._send(200, status())
        if self.path == "/api/settings":
            return self._send(200, settings_get())
        self._send(404, {"error": "not found"})

    def do_POST(self):
        # custom header = protection against CSRF from other web pages
        if self.headers.get("X-AirPi") != "1" or not self._host_ok():
            return self._send(403, {"error": "forbidden"})
        try:
            n = int(self.headers.get("Content-Length", "0"))
            if not 0 <= n <= 4096:
                return self._send(400, {"error": "bad length"})
            data = json.loads(self.rfile.read(n) or b"{}")
        except Exception:
            return self._send(400, {"error": "bad json"})
        try:
            if self.path == "/api/volume":
                return self._send(200, vol_set(data.get("percent", 0)))
            if self.path == "/api/sound-test":
                return self._send(200, sound_test())
            if self.path == "/api/source-volume":
                src, pct = data.get("source"), data.get("percent", 0)
                if src == "bluetooth":
                    return self._send(200, bt_set_volume(pct))
                if src == "airplay":
                    return self._send(200, airplay_set_volume(pct))
                return self._send(400, {"error": "source"})
            if self.path == "/api/bt/visible":
                bt_set_visible(bool(data.get("visible")))
                return self._send(200, {"ok": True})
            if self.path == "/api/bt/control":
                act = data.get("action")
                if act not in ("play", "pause", "next", "previous"):
                    return self._send(400, {"error": "action"})
                return self._send(200, {"ok": bt_control(act)})
            if self.path == "/api/restart-audio":
                threading.Thread(target=restart_audio, daemon=True).start()
                with lock:
                    airplay.update(state="idle", title="", artist="", album="", client="")
                return self._send(200, {"ok": True})
            if self.path == "/api/settings":
                res = settings_save(data)
                return self._send(200 if res.get("ok") else 400, res)
            if self.path == "/api/ntfy/test":
                lg = settings_get().get("language", "en")
                r = subprocess.run(["/usr/local/bin/airpi-notify", "test", tr("test_title", lg), tr("test_msg", lg),
                                    "3", "tada"],
                                   capture_output=True, text=True, timeout=60)
                return self._send(200 if r.returncode == 0 else 502, {"ok": r.returncode == 0})
            if self.path == "/api/reboot":
                subprocess.Popen(["sudo", "-n", "/usr/bin/systemctl", "reboot"])
                return self._send(200, {"ok": True})
        except Exception as e:
            return self._send(500, {"error": str(e)})
        self._send(404, {"error": "not found"})


class Server(ThreadingHTTPServer):
    address_family = socket.AF_INET6
    daemon_threads = True

    def server_bind(self):
        self.socket.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_V6ONLY, 0)   # IPv4 and IPv6
        super().server_bind()


if __name__ == "__main__":
    threading.Thread(target=meta_reader, daemon=True).start()
    threading.Thread(target=power_monitor, daemon=True).start()
    print(f"AirPi web UI on port {PORT}", flush=True)
    Server(("::", PORT), Handler).serve_forever()
