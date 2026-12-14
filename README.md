# AirPi Receiver

**Turn a Raspberry Pi and any speaker with an AUX input into a reliable AirPlay 2, Spotify Connect and Bluetooth receiver.**

[![Licence: MIT](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)
![Raspberry Pi 3 / 4](https://img.shields.io/badge/Raspberry%20Pi-3%20%7C%204-c51a4a)
![AirPlay 2 · Spotify Connect · Bluetooth](https://img.shields.io/badge/AirPlay%202%20·%20Spotify%20·%20Bluetooth-black)
[![Buy me a coffee](https://img.shields.io/badge/☕-Buy%20me%20a%20coffee-ffdd00)](https://buymeacoffee.com/alanes)

**English** · [Slovenčina](README.sk.md) · [中文](docs/README.zh.md) · [Español](docs/README.es.md) · [Deutsch](docs/README.de.md)

Plug your old hi-fi, powered speakers or a soundbar into the Pi's 3.5 mm jack, plug the Pi into a socket,
and about a minute later it shows up on every phone in the house. No apps to install on the phone and no
accounts to configure. It is built to run 24/7 for years without anyone touching it.

**Installation takes three questions** – the address of the Pi, the username and the password. A wizard in your
language (English, 中文, Español, Deutsch, Slovenčina) does the rest.

---

## Features

- **AirPlay 2** with multiroom: group it with HomePods, Apple TV and other AirPlay 2 speakers ([shairport-sync](https://github.com/mikebrady/shairport-sync) + [nqptp](https://github.com/mikebrady/nqptp))
- **Spotify Connect**: appears in the Spotify app under *Devices* ([raspotify](https://github.com/dtcooper/raspotify) / librespot, 320 kbps). Requires Spotify Premium.
- **Bluetooth speaker** (A2DP): pairs without a PIN and reconnects known phones automatically ([bluez-alsa](https://github.com/arkq/bluez-alsa))
- **One source at a time**: start something new and the previous source stops, the way commercial streaming speakers behave
- **Smart Bluetooth**: a phone that auto-connects when you come home but plays nothing is disconnected after 30 s, so its notification sounds don't end up on your speakers. Phones send digital silence while connected; a built-in level meter tells that apart from real music.
- **Volume from the web**: master volume, plus the volume of whoever is playing. It moves the slider on the phone too (Bluetooth AVRCP, AirPlay remote control).
- **Web page** (`http://<pi>/`): what's playing, volume, sources, Wi-Fi, power supply, temperature, sound test, settings. In 5 languages.
- **Pick only what you need**: no Spotify? No Bluetooth? Leave it out in the installer.
- **Optional AI helper**: install [Claude Code](https://www.anthropic.com/claude-code) or [Codex](https://openai.com/codex/) on the Pi; it knows the device and can check and fix it for you in plain language (your own account, nothing shared with this project).
- **Self-healing 24/7**: a guard checks every function every 30 s and repairs it step by step (details below)
- **Phone notifications** (optional, [ntfy](https://ntfy.sh)): device started, Wi-Fi recovered, undervoltage, a service crashed
- **Easy on the SD card**: logs are size-limited; survives power cuts

## What you need

| | |
|---|---|
| Raspberry Pi | **Pi 3B / 3B+ / 4B** (needs the 3.5 mm audio jack; the Pi 5 and Zero have none) |
| SD card | 8 GB or more |
| Power supply | **official Raspberry Pi supply** (Pi 3: 5.1 V / 2.5 A micro-USB, Pi 4: 5.1 V / 3 A USB-C). Weak phone chargers cause Wi-Fi and audio dropouts! |
| Speaker | anything with an AUX / line input + a 3.5 mm jack cable |
| Network | Wi-Fi or Ethernet, in the same network as your phones |

## Installation

### 1. Prepare the SD card

1. Download [Raspberry Pi Imager](https://www.raspberrypi.com/software/) on your computer.
2. Choose your Pi model and **Raspberry Pi OS Lite (64-bit)**. It is under *Raspberry Pi OS (other)*.
3. When Imager asks *"Would you like to apply OS customisation settings?"*, click **Edit settings** and set:
   - **hostname**, e.g. `airpi`
   - **username and password**. Remember them, you'll need them in step 2.
   - **Wi-Fi** name and password, and your country
   - on the *Services* tab: **Enable SSH → Use password authentication**
4. Write the card, put it into the Pi and power it on. Give it 2–3 minutes for the first boot.
5. Find the Pi's IP address in your router's list of devices, or just use `airpi.local` (the hostname + `.local`).

### 2. Install AirPi Receiver

Pick the way that suits you. All of them ask the same few questions in a step-by-step wizard
(language, a disclaimer to accept, name of the speaker, what to install, optional extras), then the Pi
downloads and builds everything by itself: **about 10 minutes, or 20–45 minutes with AirPlay 2** (it is compiled on the Pi).
Nothing is installed on your computer, and you can close it – the installation continues on the Pi.

#### 🍎 Mac – the easiest way

1. Open **Terminal** (press `⌘ Space`, type *Terminal*, press Enter).
2. Paste this line and press **Enter**:

   ```bash
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Alanes451/airpi-receiver/main/Install-AirPi.command)"
   ```

3. Answer the dialogs that pop up. When it's done, the web page address is copied to your clipboard and
   one click opens it.

<details>
<summary>Prefer double-clicking a file?</summary>

1. On this page click **Code → Download ZIP** and open the ZIP so that it unpacks.
2. Double-click **`Install-AirPi.command`**.
3. macOS says it *cannot be opened* / *Apple could not verify…*? That happens with every script from the internet
   that is not signed with a paid Apple developer account:
   1. Click **Done** (not *Move to Trash*).
   2. Open **System Settings → Privacy & Security**, scroll down and next to *"Install-AirPi.command" was blocked*
      click **Open Anyway**, then confirm with your Mac password.
   3. Double-click the file again and choose **Open**.

   Or without touching any setting: open **Terminal**, type `bash ` (with a space), drag the file into the window, press **Enter**.
</details>

#### 🪟 Windows 10 / 11

1. Download [`Install-AirPi-Windows.bat`](Install-AirPi-Windows.bat) (*Download raw file*) and double-click it.
   If Windows shows *"Windows protected your PC"*, click **More info → Run anyway**.
2. Enter the Pi's address and username, then type the Pi password when asked (it is typed straight into SSH, the
   script never sees it). The wizard continues in the same window.

#### 🐧 Linux, or directly on the Pi

```bash
ssh your-username@airpi.local
curl -fsSL https://raw.githubusercontent.com/Alanes451/airpi-receiver/main/install.sh -o airpi-install.sh
sudo bash airpi-install.sh
```

Or clone and install: `git clone https://github.com/Alanes451/airpi-receiver.git && cd airpi-receiver && sudo ./install.sh`

<details>
<summary>Installer options (for automation)</summary>

```
--lang en|zh|es|de|sk        language of the wizard, web page and notifications
--name "Living Room"         device name in AirPlay, Spotify and Bluetooth
--components LIST            airplay,spotify,bluetooth (default: all)
--ai none|claude|codex       optional AI helper ("claude,codex" for both)
--user NAME                  user who gets the AI helper (default: the user who ran sudo)
--hostname NAME              also change the Pi's hostname
--yes                        no wizard (you accept the disclaimer below); reboots at the end
--no-reboot, --detach, --force
```
Running the installer again is safe: it updates to the new version and keeps your settings.
You can also use it to add or remove a component later.
</details>

### 3. Play

| Source | How |
|---|---|
| **AirPlay** | iPhone/iPad/Mac: Control Centre → AirPlay icon → *AirPi*. To group it with other AirPlay 2 speakers, tick several of them. |
| **Spotify** | Spotify app → *Devices* icon → *AirPi* (Spotify Premium) |
| **Bluetooth** | Phone → Settings → Bluetooth → *AirPi*. No PIN; afterwards the phone reconnects by itself. |
| **Web page** | `http://<IP-address>/` or `http://airpi.local/`. Tip: on iPhone, *Share → Add to Home Screen*. |

## The web page

- **Now playing**: title, artist, source and who is playing. Play/pause/skip for Bluetooth.
- **Output volume**: master level on the jack, with a volume limit in the settings. **Source volume** controls the volume of the phone or AirPlay sender that is playing. When a guest connects over Bluetooth, you can turn them up or down from here.
- **🔊 Sound test**: says "Front left / Front right" so you can check the cabling.
- **Sources**: AirPlay / Spotify / Bluetooth status, paired phones, and a switch to hide the device from new Bluetooth devices.
- **System**: Wi-Fi and signal, power supply (undervoltage history, voltages, CPU frequency, throttling), temperature, RAM, uptime, the guard's status and its last repair.
- **Settings**: device name, language, volume limit, source arbiter, Bluetooth idle timeouts, AirPlay loudness and volume range, Spotify quality and normalisation, phone notifications.
- **Maintenance**: restart audio, reboot.

## Built to run 24/7

| Problem | What happens automatically |
|---|---|
| A service crashes | systemd restarts it immediately, always (no "start limit") |
| A service is failed/stopped | the **guard** starts it again within a minute |
| Audio stream stuck (card not advancing) | the service holding it is restarted |
| AirPlay not listening / not visible on the network | restart nqptp + shairport-sync → avahi → all audio → (20 min) reboot |
| Bluetooth adapter off / not answering | power on → restart bluetooth + bluealsa → reload driver → (20 min) reboot |
| Wi-Fi drops out | reconnect (1 min) → reload Wi-Fi driver (3 min) → reboot (10 min) |
| Web page stops answering | restart |
| Clock not synchronised, disk full, low RAM, overheating | fix or notify |
| The whole system freezes | the hardware watchdog reboots the Pi; a kernel panic reboots after 10 s |
| Power cut | everything starts by itself; logs are kept so the cause can be found |

Reboots happen only when a critical problem persists, never in the first 15 minutes after boot and at most once
every 6 hours. Wi-Fi power saving is turned off (the Pi's Wi-Fi chip drops connections with it on), and audio services
run with high priority and are protected from the out-of-memory killer.

Maintenance mode: `sudo touch /run/airpi/guard-pause` makes the guard only observe for 1 hour.

## Phone notifications (optional)

1. Install the free **ntfy** app ([iOS](https://apps.apple.com/app/ntfy/id1625396347), [Android](https://play.google.com/store/apps/details?id=io.heckel.ntfy)).
2. On the web page open **Settings → Phone notifications**, turn them on and **Save**.
3. In the ntfy app tap **+** and enter the **topic** shown on the web page, then press **Send test**.

The topic is random and works like a password. Anyone who knows it can read the notifications, so don't share it.
You can also use your own ntfy server.

## AI helper (optional)

If you chose an AI helper in the installer, connect to the Pi and type `airpi-ai`:

```bash
ssh your-username@airpi.local
airpi-ai
```

The first time, it shows a link – open it on your phone or computer and sign in with **your own** Claude
(Anthropic) or ChatGPT (OpenAI) account. Then just ask, in any language: *"Why did the music stop last night?"*,
*"Make Bluetooth reconnect faster"*, *"Is my power supply OK?"*. The helper reads instructions about this device
(`~/airpi-assistant/CLAUDE.md`), asks before anything that could cut the network or reboot the Pi, and writes
what it changed to `~/airpi-assistant/NOTES.md`. It may run a few AirPi commands without your password
(health check, apply settings, restart audio services); everything else needs your password.

- Add one later: `sudo airpi-install-ai claude` (or `codex`). Remove the workspace: `sudo airpi-install-ai remove`.
- Codex sign-in on a device without a browser uses *device code login* – if it fails, enable it in ChatGPT →
  Settings → Security.
- Usage is billed to your own AI subscription. The AirPi Receiver project never sees your account or data.

## Useful commands (on the Pi)

```bash
sudo airpi-health                          # check everything, exit code 0 = all OK
airpi-ai                                   # AI helper (if installed)
journalctl -u airpi-guard -b               # what the guard did since boot
journalctl -u airpi-arbiter -u airpi-bt-idle -b
sudo airpi-uninstall                       # remove AirPi Receiver (add --purge to remove everything)
```

## Troubleshooting

- **Wi-Fi or audio drops out, the web page shows "Undervoltage"**: the power supply or cable is too weak. This is the most
  common problem with Raspberry Pis. Use the official power supply.
- **Bluetooth audio crackles**: on the Pi, Wi-Fi and Bluetooth share one radio chip. Connect the Pi to **5 GHz Wi-Fi** or
  Ethernet, and keep the phone within a few metres.
- **AirPlay/Spotify device does not show up**: the phone and the Pi must be in the same network, and the router must allow
  multicast/mDNS between devices. Turn off "client isolation" / "AP isolation" on guest networks.
- **Spotify does not show the device**: Spotify Connect via librespot requires a Spotify Premium account.
- **Can't group with my AirPlay speaker**: only AirPlay **2** devices can be grouped; older AirPlay 1 receivers cannot.

## How it works

```
iPhone/Mac ──AirPlay 2──► shairport-sync ──────────────► hw:Headphones ─┐
Spotify app ──Connect───► librespot (raspotify) ───────► jack (plug)  ──┼──► 3.5 mm jack ──► speaker
Phone ──Bluetooth A2DP──► bluealsa ► bluealsa-aplay ► level meter ► softvol "Bluetooth" ─┘
                                                     (the bcm2835 card mixes 8 hardware streams itself)
airpi-arbiter: only one source plays │ airpi-bt-idle: disconnects silent phones │ airpi-bt-volume: phone ⇄ web volume
airpi-guard + airpi-wifi-watchdog: self-healing │ airpi-web: web page (port 80, unprivileged user)
```

All AirPi Receiver code is small Python/Bash scripts and systemd units, plus a tiny C level meter, in [`rootfs/`](rootfs) and [`src/`](src).
Settings are stored in `/var/lib/airpi/settings.json`. The root helper `airpi-apply` validates them and generates the
configuration of all services.

## Security notes

- **Your password stays with you.** The Mac installer keeps it only in memory while it runs and sends it only through
  the encrypted SSH connection (never on a command line, never in a log, never to anyone else). The Windows and Linux
  ways let you type it straight into SSH/sudo. Nothing is uploaded anywhere except the normal downloads from GitHub,
  Debian and the raspotify repository.
- No accounts: Spotify Connect and AirPlay work without logging in on the Pi, so there are no credentials stored on it.
- The web page has **no password** and is meant for your home network only. Don't expose port 80 to the internet.
  Open it by IP address or as `http://<name>.local/` – other names are refused (protection against DNS rebinding),
  and it only accepts requests from its own page (CSRF protection).
- While the device is visible over Bluetooth, anyone nearby can pair a phone and play audio, like with any Bluetooth
  speaker. Turn off *Visible to new Bluetooth devices* on the web page once your phones are paired.
  Only audio is accepted over Bluetooth – keyboards, mice and Bluetooth networking are switched off.

## Disclaimer

AirPi Receiver is free open-source software, provided **"as is", without warranty of any kind** (see the [MIT licence](LICENSE)).
The authors and contributors are **not liable for any damage, data loss or other problems** caused by using it.
The installer changes system settings of the Raspberry Pi – use a freshly flashed SD card without important data.
You use it at your own risk.

## Credits & licences

AirPi Receiver is released under the [MIT licence](LICENSE). It builds on excellent open-source projects that the installer
downloads from their official sources. They are not included in this repository:
[shairport-sync](https://github.com/mikebrady/shairport-sync) and [nqptp](https://github.com/mikebrady/nqptp) by Mike Brady,
[raspotify](https://github.com/dtcooper/raspotify) / [librespot](https://github.com/librespot-org/librespot),
[bluez-alsa](https://github.com/arkq/bluez-alsa), BlueZ, ALSA, Avahi and Raspberry Pi OS. Each has its own licence.

AirPlay is a trademark of Apple Inc., Spotify is a trademark of Spotify AB, Bluetooth is a trademark of Bluetooth SIG,
Raspberry Pi is a trademark of Raspberry Pi Ltd. This project is not affiliated with any of them.

## Support

AirPi Receiver is free and made in spare time. If it brought music back to your old speakers:

- ⭐ **star this repository** – it helps other people find it,
- ☕ **buy me a coffee** – it keeps the project going:

[![Buy me a coffee](https://img.shields.io/badge/Buy%20me%20a%20coffee-☕-ffdd00?style=for-the-badge)](https://buymeacoffee.com/alanes)

Bug reports, translations and pull requests are welcome – see [CONTRIBUTING.md](CONTRIBUTING.md).
