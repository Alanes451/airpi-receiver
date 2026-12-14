# AirPi Receiver

**Macht aus einem Raspberry Pi und einem beliebigen Lautsprecher mit AUX-Eingang einen zuverlässigen AirPlay-2-, Spotify-Connect- und Bluetooth-Empfänger.**

[English](../README.md) · [Slovenčina](../README.sk.md) · [中文](README.zh.md) · [Español](README.es.md) · **Deutsch** · [☕ Spendier mir einen Kaffee](https://buymeacoffee.com/alanes)

Alte Stereoanlage, Aktivlautsprecher oder Soundbar an die 3,5-mm-Buchse des Pi anschließen, Pi einstecken – etwa eine
Minute später taucht er auf jedem Handy im Haushalt auf. Keine App, kein Konto. Gebaut für den Dauerbetrieb rund um die Uhr,
mit Selbstheilung.

> Diese Seite ist eine Kurzanleitung. Die vollständige Dokumentation (Englisch) steht in [README.md](../README.md).

## Funktionen

- **AirPlay 2** (Multiroom mit HomePod u. a.), **Spotify Connect** (Premium nötig), **Bluetooth** (ohne PIN)
- Nur installieren, was du brauchst; es spielt immer nur eine Quelle
- Webseite (`http://<adresse-des-pi>/`): was läuft, Lautstärke, Status, Einstellungen – in 5 Sprachen
- Selbstheilender Wächter, WLAN-Wächter, optionale Benachrichtigungen aufs Handy (ntfy)
- Optionaler KI-Helfer (Claude Code oder Codex) mit deinem eigenen Konto

## Du brauchst

- Raspberry Pi **3B / 3B+ / 4B** (mit 3,5-mm-Buchse; Pi 5 und Zero haben keine), SD-Karte ab 8 GB
- **Offizielles Netzteil** (schwache Ladegeräte verursachen WLAN- und Tonaussetzer) und einen Lautsprecher mit AUX-Eingang

## Installation

1. **Raspberry Pi OS Lite (64-bit)** mit dem [Raspberry Pi Imager](https://www.raspberrypi.com/software/) schreiben.
   In den Anpassungen Hostname (z. B. `airpi`), Benutzername und Passwort, WLAN festlegen und **SSH (mit Passwort) aktivieren**.
2. AirPi Receiver installieren (ein Schritt-für-Schritt-Assistent führt dich, auch auf Deutsch):
   - **Mac**: Terminal öffnen, diese Zeile einfügen und Enter drücken:
     ```bash
     /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Alanes451/airpi-receiver/main/Install-AirPi.command)"
     ```
   - **Windows**: [`Install-AirPi-Windows.bat`](../Install-AirPi-Windows.bat) herunterladen und doppelklicken (bei SmartScreen: „Weitere Informationen → Trotzdem ausführen“).
   - **Linux / direkt auf dem Pi**:
     ```bash
     ssh dein-benutzer@airpi.local
     curl -fsSL https://raw.githubusercontent.com/Alanes451/airpi-receiver/main/install.sh -o airpi-install.sh && sudo bash airpi-install.sh
     ```
3. Nach etwa 10 Minuten (mit AirPlay 2: 20–45) ist er bereit: AirPlay (Kontrollzentrum), Spotify (Geräte), Bluetooth (Einstellungen → Bluetooth).

## Haftungsausschluss

AirPi Receiver ist freie Software und wird „wie besehen“ ohne jegliche Gewährleistung bereitgestellt ([MIT-Lizenz](../LICENSE)). Die Autoren
haften nicht für Schäden, Datenverlust oder andere Probleme. Verwende eine SD-Karte ohne wichtige Daten; die Nutzung erfolgt auf eigenes Risiko.

## Unterstützen

Wenn er deine alten Lautsprecher wieder zum Klingen bringt: ⭐ gib dem Repository einen Stern oder ☕ [spendier mir einen Kaffee](https://buymeacoffee.com/alanes). Danke!
