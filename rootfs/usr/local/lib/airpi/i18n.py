"""AirPi Receiver – translations of messages shown to people (phone notifications, guard status in the web UI).

Languages: en (English), zh (中文, Simplified Chinese), es (Español), de (Deutsch), sk (Slovenčina).
Usage:   from i18n import tr;  tr("svc_restart", u="raspotify", st="failed")
CLI:     airpi-msg KEY [name=value ...]
The language comes from AIRPI_LANG (environment, or /etc/default/airpi). Missing translations fall back to English.
Contributions of new languages are welcome: add a column to every entry and to LANGS."""
import os
import re

LANGS = ("en", "zh", "es", "de", "sk")

#      key: (English, 中文, Español, Deutsch, Slovenčina)
M = {
    # ---- guard (airpi-guard)
    "fixed_title": ("guard fixed something", "守护程序已自动修复", "el guardián reparó algo", "Wächter hat etwas repariert",
                    "strážca zasiahol"),
    "persists_title": ("guard: problem persists", "守护程序：问题仍然存在", "guardián: el problema persiste",
                       "Wächter: Problem besteht weiter", "strážca: problém trvá"),
    "rebooted_recently": ("{reason} – rebooted recently, waiting", "{reason} – 最近已重启过，等待中",
                          "{reason} – se reinició hace poco, esperando", "{reason} – kürzlich neu gestartet, warte",
                          "{reason} – nedávno bol reštart, čakám"),
    "rebooting_title": ("rebooting", "正在重启", "reiniciando", "Neustart", "reštartujem"),
    "guard_reason": ("Guard: {reason}", "守护程序：{reason}", "Guardián: {reason}", "Wächter: {reason}", "Strážca: {reason}"),
    "systemctl_dead": ("systemctl does not respond", "systemctl 无响应", "systemctl no responde", "systemctl antwortet nicht",
                       "systemctl neodpovedá"),
    "svc_restart": ("service {u} was {st} -> restart", "服务 {u} 状态为 {st} → 重启", "el servicio {u} estaba {st} → reinicio",
                    "Dienst {u} war {st} → Neustart", "služba {u} bola {st} → reštart"),
    "all_running": ("all running", "全部运行中", "todo en marcha", "alle laufen", "všetky bežia"),
    "systemd_dead": ("systemd/D-Bus does not respond", "systemd/D-Bus 无响应", "systemd/D-Bus no responde",
                     "systemd/D-Bus antwortet nicht", "systemd/D-Bus neodpovedá"),
    "card_missing": ("sound card Headphones is missing", "找不到声卡 Headphones", "falta la tarjeta de sonido Headphones",
                     "Soundkarte Headphones fehlt", "zvuková karta Headphones chýba"),
    "stalled_stream": ("stalled stream ({x})", "音频流卡住（{x}）", "flujo de audio atascado ({x})", "Audiostream hängt ({x})",
                       "zaseknutý prúd ({x})"),
    "stalled_restart": ("stalled audio ({u}) -> restart", "音频卡住（{u}）→ 重启", "audio atascado ({u}) → reinicio",
                        "Audio hängt ({u}) → Neustart", "zaseknutý zvuk ({u}) → reštart"),
    "streams_running": ("{n} stream(s) running", "{n} 个音频流运行中", "{n} flujo(s) en marcha", "{n} Stream(s) aktiv",
                        "{n} prúd(y) bežia"),
    "not_listening": ("not listening: {x}", "未在监听：{x}", "no escucha: {x}", "lauscht nicht: {x}", "nepočúva: {x}"),
    "listening": ("listening", "正在监听", "escuchando", "lauscht", "počúva"),
    "no_network": ("no network – skipped (the Wi-Fi watchdog handles it)", "无网络 – 跳过（由 Wi-Fi 守护程序处理）",
                   "sin red – omitido (lo gestiona el vigilante Wi-Fi)", "kein Netz – übersprungen (Wi-Fi-Wächter kümmert sich)",
                   "bez siete – preskočené (rieši strážca Wi-Fi)"),
    "not_visible": ("not visible on the network: {x}", "网络中不可见：{x}", "no visible en la red: {x}", "im Netz nicht sichtbar: {x}",
                    "v sieti nevidno: {x}"),
    "visible": ("visible on the network", "网络中可见", "visible en la red", "im Netz sichtbar", "viditeľné v sieti"),
    "hci_missing": ("Bluetooth adapter hci0 is missing", "找不到蓝牙适配器 hci0", "falta el adaptador Bluetooth hci0",
                    "Bluetooth-Adapter hci0 fehlt", "Bluetooth adaptér hci0 chýba"),
    "bluetoothd_dead": ("bluetoothd does not respond", "bluetoothd 无响应", "bluetoothd no responde", "bluetoothd antwortet nicht",
                        "bluetoothd neodpovedá"),
    "adapter_off": ("adapter powered off", "适配器已关闭", "adaptador apagado", "Adapter ausgeschaltet", "adaptér vypnutý"),
    "bluealsa_dead": ("bluealsa does not respond", "bluealsa 无响应", "bluealsa no responde", "bluealsa antwortet nicht",
                      "bluealsa neodpovedá"),
    "bt_on": ("on", "已开启", "encendido", "an", "zapnutý"),
    "no_answer": ("no answer ({x})", "无响应（{x}）", "sin respuesta ({x})", "keine Antwort ({x})", "neodpovedá ({x})"),
    "waiting": ("waiting", "等待中", "esperando", "warte", "čakám"),
    "starting_waiting": ("starting – waiting", "启动中 – 等待", "arrancando – esperando", "Start – warte", "štart – čakám"),
    "synced": ("synchronized", "已同步", "sincronizado", "synchronisiert", "zosynchronizovaný"),
    "not_synced": ("not synchronized", "未同步", "no sincronizado", "nicht synchronisiert", "nesynchronizovaný"),
    "disk_ro": ("root file system is read-only (SD card error?)", "根文件系统为只读（SD 卡故障？）",
                "el sistema de archivos es de solo lectura (¿fallo de la tarjeta SD?)",
                "Dateisystem ist schreibgeschützt (SD-Karten-Fehler?)", "koreňový disk je iba na čítanie (chyba SD karty?)"),
    "disk_low": ("low disk space: {n} MB", "磁盘空间不足：{n} MB", "poco espacio en disco: {n} MB", "wenig Speicherplatz: {n} MB",
                 "málo miesta: {n} MB"),
    "disk_free": ("{n} MB free", "剩余 {n} MB", "{n} MB libres", "{n} MB frei", "voľné {n} MB"),
    "ram": ("{n} MB RAM available", "可用内存 {n} MB", "{n} MB de RAM disponibles", "{n} MB RAM verfügbar", "voľná RAM {n} MB"),
    # guard escalation steps
    "s_sys": ("systemd/D-Bus unresponsive for 5 min", "systemd/D-Bus 已 5 分钟无响应", "systemd/D-Bus sin respuesta durante 5 min",
              "systemd/D-Bus seit 5 min ohne Antwort", "systemd/D-Bus neodpovedá 5 min"),
    "s_card": ("sound card missing", "找不到声卡", "falta la tarjeta de sonido", "Soundkarte fehlt", "zvuková karta chýba"),
    "s_ap1": ("AirPlay not listening -> restart nqptp + shairport-sync", "AirPlay 未监听 → 重启 nqptp + shairport-sync",
              "AirPlay no escucha → reinicio de nqptp + shairport-sync", "AirPlay lauscht nicht → Neustart nqptp + shairport-sync",
              "AirPlay nepočúva → reštart nqptp + shairport-sync"),
    "s_ap2": ("AirPlay still down -> restart all audio", "AirPlay 仍不可用 → 重启全部音频服务",
              "AirPlay sigue sin funcionar → reinicio de todo el audio", "AirPlay geht weiterhin nicht → Neustart aller Audiodienste",
              "AirPlay stále nejde → reštart celého audia"),
    "s_ap3": ("AirPlay down for 20 min", "AirPlay 已 20 分钟不可用", "AirPlay caído durante 20 min", "AirPlay seit 20 min ausgefallen",
              "AirPlay nejde 20 min"),
    "s_md1": ("not visible on the network -> restart avahi", "网络中不可见 → 重启 avahi", "no visible en la red → reinicio de avahi",
              "im Netz nicht sichtbar → Neustart avahi", "zariadenie nevidno v sieti → reštart avahi"),
    "s_md2": ("still not visible -> restart avahi and the audio sources", "仍不可见 → 重启 avahi 和音源",
              "sigue sin verse → reinicio de avahi y las fuentes", "weiter nicht sichtbar → Neustart avahi und Quellen",
              "stále nevidno → reštart avahi a zdrojov"),
    "s_md3": ("not visible on the network for 20 min", "已 20 分钟在网络中不可见", "no visible en la red durante 20 min",
              "seit 20 min im Netz nicht sichtbar", "zariadenie nevidno v sieti 20 min"),
    "s_bt1": ("Bluetooth -> powering the adapter on", "蓝牙 → 打开适配器", "Bluetooth → encendiendo el adaptador",
              "Bluetooth → Adapter wird eingeschaltet", "Bluetooth → zapínam adaptér"),
    "s_bt2": ("Bluetooth -> restart bluetooth + bluealsa", "蓝牙 → 重启 bluetooth + bluealsa", "Bluetooth → reinicio de bluetooth + bluealsa",
              "Bluetooth → Neustart bluetooth + bluealsa", "Bluetooth → reštart bluetooth + bluealsa"),
    "s_bt3": ("Bluetooth -> reload driver (hci_uart)", "蓝牙 → 重新加载驱动（hci_uart）", "Bluetooth → recarga del controlador (hci_uart)",
              "Bluetooth → Treiber neu laden (hci_uart)", "Bluetooth → reštart ovládača (hci_uart)"),
    "s_bt4": ("Bluetooth down for 20 min", "蓝牙已 20 分钟不可用", "Bluetooth caído durante 20 min", "Bluetooth seit 20 min ausgefallen",
              "Bluetooth nejde 20 min"),
    "s_web": ("web page not answering -> restart", "网页无响应 → 重启", "la página web no responde → reinicio",
              "Webseite antwortet nicht → Neustart", "web neodpovedá → reštart"),
    "s_time": ("clock not synchronized -> restart timesyncd", "时钟未同步 → 重启 timesyncd", "reloj sin sincronizar → reinicio de timesyncd",
               "Uhr nicht synchronisiert → Neustart timesyncd", "čas nie je zosynchronizovaný → reštart timesyncd"),
    "s_disk1": ("low space / disk problem -> cleaning logs and package cache", "空间不足/磁盘问题 → 清理日志和软件包缓存",
                "poco espacio / problema de disco → limpiando registros y caché", "wenig Platz / Datenträgerproblem → Logs und Paket-Cache bereinigen",
                "málo miesta / disk → čistím logy a apt"),
    "s_disk2": ("disk read-only or full", "磁盘只读或已满", "disco de solo lectura o lleno", "Datenträger schreibgeschützt oder voll",
                "disk je iba na čítanie alebo plný"),
    "s_ram": ("running out of RAM", "内存不足", "se está agotando la RAM", "Arbeitsspeicher wird knapp", "dochádza RAM"),
    "s_temp": ("the Pi is overheating (>= 80 °C)", "树莓派过热（≥ 80 °C）", "la Pi se está sobrecalentando (≥ 80 °C)",
               "der Pi überhitzt (≥ 80 °C)", "Pi je prehriate (≥ 80 °C)"),
    # ---- Wi-Fi watchdog
    "uv_title": ("Undervoltage!", "电压不足！", "¡Bajo voltaje!", "Unterspannung!", "Podpätie!"),
    "uv_msg": ("The power supply is too weak ({t}). Wi-Fi and audio may drop out – use the official power supply and a short, thick cable.",
               "电源功率不足（{t}）。Wi-Fi 和音频可能会中断 – 请使用官方电源和短而粗的线缆。",
               "La fuente de alimentación es demasiado débil ({t}). El Wi-Fi y el audio pueden cortarse – usa la fuente oficial y un cable corto y grueso.",
               "Das Netzteil ist zu schwach ({t}). WLAN und Ton können aussetzen – offizielles Netzteil und ein kurzes, dickes Kabel verwenden.",
               "Zdroj nestačí ({t}). Wi-Fi a zvuk môžu vypadávať – použi oficiálny zdroj a krátky hrubý kábel."),
    "svc_title": ("Service {u} crashed", "服务 {u} 崩溃", "El servicio {u} falló", "Dienst {u} abgestürzt", "Služba {u} spadla"),
    "svc_msg": ("It was restarted automatically ({n}× in total). Details: journalctl -u {u} -b",
                "已自动重启（共 {n} 次）。详情：journalctl -u {u} -b",
                "Se reinició automáticamente ({n}× en total). Detalles: journalctl -u {u} -b",
                "Wurde automatisch neu gestartet (insgesamt {n}×). Details: journalctl -u {u} -b",
                "Systém ju automaticky reštartoval (spolu {n}×). Detail: journalctl -u {u} -b"),
    "wifi_title": ("Wi-Fi is back", "Wi-Fi 已恢复", "El Wi-Fi ha vuelto", "WLAN ist wieder da", "Wi-Fi znova funguje"),
    "wifi_msg": ("The outage lasted about {m} min. The watchdog fixed it by itself.", "中断约 {m} 分钟，守护程序已自动修复。",
                 "El corte duró unos {m} min. El vigilante lo arregló solo.", "Der Ausfall dauerte etwa {m} min. Der Wächter hat es selbst behoben.",
                 "Výpadok trval asi {m} min. Strážca to obnovil sám."),
    # ---- boot report
    "boot_title": ("back online", "已重新上线", "de nuevo en línea", "wieder online", "znova online"),
    "boot_started": ("Started {t}.", "启动于 {t}。", "Iniciado {t}.", "Gestartet {t}.", "Spustené {t}."),
    "boot_ok": ("Check: all OK", "检查：一切正常", "Comprobación: todo OK", "Prüfung: alles OK", "Kontrola: všetko OK"),
    "boot_bad": ("Check found problems:", "检查发现问题：", "La comprobación encontró problemas:", "Prüfung hat Probleme gefunden:",
                 "Kontrola našla problémy:"),
    # ---- web
    "test_title": ("test notification", "测试通知", "notificación de prueba", "Testbenachrichtigung", "test hlásení"),
    "test_msg": ("If you can see this, notifications work.", "如果你看到这条消息，说明通知正常。", "Si ves esto, las notificaciones funcionan.",
                 "Wenn du das siehst, funktionieren die Benachrichtigungen.", "Ak toto vidíš, hlásenia fungujú."),
}


def lang():
    lg = os.environ.get("AIRPI_LANG", "")
    if not lg:
        try:
            with open("/etc/default/airpi", encoding="utf-8") as f:
                m = re.search(r"^AIRPI_LANG=\"?(\w+)", f.read(), re.M)
                lg = m.group(1) if m else ""
        except OSError:
            pass
    return lg if lg in LANGS else "en"


def tr(key, lg=None, **kw):
    row = M.get(key)
    if not row:
        return key
    lg = lg if lg in LANGS else lang()
    s = row[LANGS.index(lg)] or row[0]
    try:
        return s.format(**kw)
    except (KeyError, IndexError):
        return s
