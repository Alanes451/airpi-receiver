#!/bin/bash
# AirPi Receiver – uninstaller (installed as /usr/local/sbin/airpi-uninstall).
#     sudo airpi-uninstall            remove AirPi Receiver, restore the original Bluetooth/raspotify config
#     sudo airpi-uninstall --purge    also remove raspotify, shairport-sync and nqptp, and the settings
set -uo pipefail
[ "$(id -u)" = 0 ] || { echo "Please run as root: sudo $0 $*"; exit 1; }
PURGE=0; [ "${1:-}" = --purge ] && PURGE=1
LIST=/var/lib/airpi/installed-files

echo "Stopping AirPi Receiver services..."
UNITS=(airpi-guard airpi-boot-report airpi-web airpi-arbiter airpi-bt-agent airpi-bt-idle airpi-bt-volume airpi-wifi-watchdog)
systemctl disable --now "${UNITS[@]}" 2>/dev/null

echo "Removing files..."
if [ -f $LIST ]; then
  while IFS= read -r f; do [ -n "$f" ] && rm -f "$f"; done < $LIST
fi
rmdir /etc/systemd/system/*.service.d 2>/dev/null
rm -rf /opt/airpi /usr/local/lib/airpi /run/airpi
rm -f /etc/sudoers.d/airpi-ai        # limited rights of the optional AI helper (Claude Code / Codex stay installed)
[ -f /etc/bluetooth/main.conf.airpi-orig ] && mv /etc/bluetooth/main.conf.airpi-orig /etc/bluetooth/main.conf
[ -f /etc/asound.conf.airpi-orig ] && mv /etc/asound.conf.airpi-orig /etc/asound.conf
[ -f /etc/raspotify/conf.airpi-orig ] && mv /etc/raspotify/conf.airpi-orig /etc/raspotify/conf
rm -f /etc/default/airpi
systemctl daemon-reload
sysctl -q --system >/dev/null 2>&1

if [ $PURGE = 1 ]; then
  echo "Removing raspotify, shairport-sync and nqptp..."
  systemctl disable --now shairport-sync nqptp raspotify 2>/dev/null
  apt-get purge -y -q raspotify >/dev/null 2>&1
  rm -f /etc/apt/sources.list.d/raspotify.list /usr/share/keyrings/raspotify_key.asc
  rm -f /usr/local/bin/shairport-sync /usr/local/bin/nqptp /etc/shairport-sync.conf* \
        /lib/systemd/system/shairport-sync.service /lib/systemd/system/nqptp.service
  rm -rf /var/lib/airpi /var/log/airpi-install.log
  userdel airpi 2>/dev/null
  systemctl daemon-reload
else
  rm -f $LIST /var/lib/airpi/installed
  echo "Kept: settings in /var/lib/airpi, raspotify, shairport-sync and nqptp (use --purge to remove them)."
fi
systemctl restart bluetooth bluealsa bluealsa-aplay 2>/dev/null
echo "AirPi Receiver was removed. A reboot is recommended: sudo reboot"
