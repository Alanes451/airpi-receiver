# Changelog

## 1.0.0 – first public release

- AirPlay 2 (shairport-sync 5.8.2 + nqptp 1.2.9), Spotify Connect (raspotify), Bluetooth A2DP (bluez-alsa)
- Source arbiter, Bluetooth idle guard with a level meter, phone ⇄ web volume sync
- Web page in English, 中文, Español, Deutsch and Slovenčina
- Self-healing guard, Wi-Fi watchdog, hardware watchdog, phone notifications (ntfy)
- Step-by-step installers for Mac (dialogs), Windows and Linux / the Pi (wizard), component choice,
  installation in the background (survives a dropped connection)
- Optional AI helper: Claude Code or Codex (`airpi-ai`)
- Security: the web page answers only to its IP / `<name>.local` (DNS rebinding), needs its own header (CSRF),
  can't be framed, and changes settings only through a validating root helper; the installers never run from `/tmp`;
  AirPlay sources are checked against known commits; Bluetooth accepts audio only (no HID/PAN)
