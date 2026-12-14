# Contributing to AirPi Receiver

Thanks for helping! Bug reports, translations, documentation and code are all welcome.

## Reporting a problem

Please open an issue with:
- your Raspberry Pi model and power supply, Raspberry Pi OS version (`cat /etc/os-release`),
- what you did, what you expected and what happened,
- the output of `sudo airpi-health`, and the relevant log (`journalctl -u <service> -b`).

**Before posting logs, remove anything private**: Wi-Fi names, IP/MAC addresses, device names, ntfy topic.

## Translations

AirPi Receiver speaks English, 中文, Español, Deutsch and Slovenčina. Texts live in three places:
- `i18n/installer.tsv` – installer wizard (Mac dialogs and the Pi wizard); one column per language,
  `\n` = new line, `{name}` = placeholder,
- `rootfs/usr/local/lib/airpi/i18n.py` – phone notifications and guard messages,
- `rootfs/opt/airpi/web/index.html` – the web page (`I18N` dictionary).

To improve a translation, edit the text and open a pull request. To add a language, add a column/entry in all
three places and the language code to `LANGS` in `i18n.py`, `choice(...)` in `airpi-apply`, the `--lang` check
in `install.sh` and the language lists of the installers.

## Code

- Shell scripts: `bash -n file` must pass; please also run `shellcheck` if you have it.
  `Install-AirPi.command` must keep working with the **bash 3.2** that ships with macOS.
- Python scripts: standard library + `python3-dbus` / `python3-gi` only (Debian packages, no pip).
- Test on a real Raspberry Pi 3 or 4 with a fresh Raspberry Pi OS Lite, ideally both a first install and a re-install.
- Run `tools/privacy-check.sh` before committing – it looks for private IP/MAC/e-mail addresses.
- Keep it simple: this runs 24/7 on a small device, so fewer moving parts is better.

By contributing you agree that your contribution is released under the [MIT licence](LICENSE).
