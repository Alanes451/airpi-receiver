#!/bin/bash
# AirPi Receiver – installer. Run it ON the Raspberry Pi:
#
#     curl -fsSL https://raw.githubusercontent.com/Alanes451/airpi-receiver/main/install.sh -o airpi-install.sh
#     sudo bash airpi-install.sh             (a step-by-step wizard asks everything)
#
# or from a downloaded/cloned folder:  sudo ./install.sh
#
# Options (all optional – without --yes the wizard asks):
#     --lang en|zh|es|de|sk        language of the wizard, the web page and the notifications
#     --name "Living Room"         device name in AirPlay, Spotify and Bluetooth (default: AirPi)
#     --components LIST            what to install, comma separated: airplay,spotify,bluetooth (default: all)
#     --ai none|claude|codex       optional AI helper (Claude Code / Codex), also "claude,codex"
#     --user NAME                  user who gets the AI helper (default: the user who ran sudo)
#     --hostname NAME              also change the Pi's hostname
#     --yes                        no wizard, no questions (you accept the disclaimer in the README); reboot at the end
#     --no-reboot                  do not reboot at the end
#     --detach                     run the installation as a background service and follow its log, so that a
#                                  dropped SSH connection does not stop it (the wizard always does this)
#     --force                      try even on an unsupported OS version
#
# Running it again is safe: it updates everything to this version and keeps your settings.
# AirPi Receiver is provided "as is", without warranty of any kind (MIT licence) – see the README.
set -euo pipefail

REPO_URL="https://github.com/Alanes451/airpi-receiver"
SUPPORT_URL="https://buymeacoffee.com/alanes"
NQPTP_VERSION="${NQPTP_VERSION:-1.2.9}"
SHAIRPORT_VERSION="${SHAIRPORT_VERSION:-5.8.2}"
# expected commits of the default versions (a moved tag is refused); read via ${!var}
# shellcheck disable=SC2034
NQPTP_SHA_1_2_9=ab8fb67483411640fd7f1e193889482f2421c37c
# shellcheck disable=SC2034
SHAIRPORT_SHA_5_8_2=28b969a4137090d59c7fc8c18c2e1665d6ef7822

NAME=""; LANG_SET=""; COMPONENTS=""; AI=""; AI_USER="${SUDO_USER:-}"; NEW_HOSTNAME=""; YES=0; REBOOT=ask; FORCE=0; DETACH=0
ARGS=("$@")
while [ $# -gt 0 ]; do
  case "$1" in
    --name) NAME="${2:-}"; shift 2 ;;
    --lang) LANG_SET="${2:-}"; shift 2 ;;
    --components) COMPONENTS="${2:-}"; shift 2 ;;
    --ai) AI="${2:-}"; shift 2 ;;
    --user) AI_USER="${2:-}"; shift 2 ;;
    --hostname) NEW_HOSTNAME="${2:-}"; shift 2 ;;
    --yes|-y) YES=1; shift ;;
    --no-reboot) REBOOT=no; shift ;;
    --force) FORCE=1; shift ;;
    --detach) DETACH=1; shift ;;
    -h|--help) sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $1 (see --help)"; exit 2 ;;
  esac
done

if [ -t 1 ] || [ "${AIRPI_COLOR:-0}" = 1 ]; then B=$'\e[1m'; C=$'\e[1;36m'; G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; N=$'\e[0m'
else B=; C=; G=; Y=; R=; N=; fi
STEP=0; STEPS=9
step() { STEP=$((STEP + 1)); printf '\n%s== [%d/%d] %s%s\n' "$C" "$STEP" "$STEPS" "$*" "$N"; }
ok()   { printf '  %s✔%s %s\n' "$G" "$N" "$*"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$*"; }
die()  { printf '\n%s✘ %s%s\n' "$R" "$*" "$N"; exit 1; }

[ "$(id -u)" = 0 ] || die "Please run as root: sudo bash $0"

# ------------------------------------------------------------ bootstrap (when only this file was downloaded)
D="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || echo /nonexistent)"
cd /                       # never run root commands (python3 imports) from a directory other users can write to
# use the files next to this script only if nobody else could have put them there:
# the folder must belong to root or to the user who ran sudo, and must not be writable by others
src_ok() {
  local own; own=$(stat -c %u "$1" 2>/dev/null) || return 1
  { [ "$own" = 0 ] || [ "$own" = "${SUDO_UID:-0}" ]; } || return 1
  [ -z "$(find "$1" -maxdepth 0 -perm -0002 2>/dev/null)" ]
}
if [ ! -d "$D/rootfs" ] || [ ! -f "$D/src/bt-meter.c" ] || ! src_ok "$D"; then
  echo "Downloading AirPi Receiver from $REPO_URL ..."
  command -v git >/dev/null || { apt-get update -qq && apt-get install -y -qq git; } >/dev/null
  T=$(mktemp -d /tmp/airpi-receiver.XXXXXX)
  git clone -q --depth 1 "$REPO_URL" "$T/airpi-receiver" || die "Download failed – check the internet connection."
  exec bash "$T/airpi-receiver/install.sh" "${ARGS[@]}"
fi
VERSION=$(cat "$D/VERSION" 2>/dev/null || echo dev)
TSV="$D/i18n/installer.tsv"

# ------------------------------------------------------------ translations (i18n/installer.tsv)
# keep the previous choices when the installer is run again
OLD_LANG=$(python3 -I -c 'import json;print(json.load(open("/var/lib/airpi/settings.json")).get("language",""))' 2>/dev/null || true)
OLD_FEAT=$(python3 -I -c 'import json;d=json.load(open("/var/lib/airpi/features.json"));print(",".join(k for k in ("airplay","spotify","bluetooth") if d.get(k)))' 2>/dev/null || true)
case "${LANG_SET:-${OLD_LANG:-}}" in en|zh|es|de|sk) LG="${LANG_SET:-$OLD_LANG}" ;; *) LG=en ;; esac
[ -z "$LANG_SET" ] || [ "$LANG_SET" = "$LG" ] || die "--lang must be one of: en zh es de sk"
lcol() { case "$LG" in zh) echo 3 ;; es) echo 4 ;; de) echo 5 ;; sk) echo 6 ;; *) echo 2 ;; esac; }
# msg KEY [name=value ...] – text in the chosen language, {name} placeholders replaced
msg() {
  awk -F'\t' '
    function rep(s, p, v,   o, i) { o = ""; while ((i = index(s, p)) > 0) { o = o substr(s, 1, i - 1) v; s = substr(s, i + length(p)) } return o s }
    BEGIN { k = ARGV[1]; c = ARGV[2]; n = 0
            for (i = 4; i < ARGC; i++) { j = index(ARGV[i], "="); ks[n] = substr(ARGV[i], 1, j - 1); vs[n] = substr(ARGV[i], j + 1); n++; ARGV[i] = "" }
            ARGV[1] = ""; ARGV[2] = "" }
    $1 == k { s = ($c != "") ? $c : $2; gsub(/\\n/, "\n", s); for (j = 0; j < n; j++) s = rep(s, "{" ks[j] "}", vs[j]); print s; exit }
  ' "$1" "$(lcol)" "$TSV" "${@:2}"
}

# ------------------------------------------------------------ wizard (whiptail dialogs on the terminal)
WIZARD=0
if [ $YES = 0 ] && [ -r /dev/tty ] && { [ -t 0 ] || [ -t 1 ]; }; then WIZARD=1; fi
if [ $WIZARD = 1 ]; then
  case "$(locale charmap 2>/dev/null)" in UTF-8) ;; *) export LANG=C.UTF-8 LC_ALL=C.UTF-8 ;; esac
  HAVE_WT=0; command -v whiptail >/dev/null && HAVE_WT=1
  # wt ARGS... – whiptail on the terminal, result on stdout
  wt() { whiptail --backtitle "AirPi Receiver $VERSION" "$@" 3>&1 1>/dev/tty 2>&3 </dev/tty; }
  ask_yesno() {   # ask_yesno TEXT YES-LABEL NO-LABEL
    if [ $HAVE_WT = 1 ]; then wt --title "$(msg title)" --yes-button "$2" --no-button "$3" --yesno "$1" 22 76
    else printf '\n%s\n[%s = y / %s = n] ' "$1" "$2" "$3" >/dev/tty; read -r a </dev/tty; [[ "$a" == [yYjJ]* ]]; fi
  }
  ask_msg() {
    if [ $HAVE_WT = 1 ]; then wt --title "$(msg title)" --ok-button "$(msg continue)" --msgbox "$1" 22 76
    else printf '\n%s\n[Enter] ' "$1" >/dev/tty; read -r _ </dev/tty; fi
  }
  ask_input() {   # ask_input TEXT DEFAULT
    if [ $HAVE_WT = 1 ]; then wt --title "$(msg title)" --ok-button "$(msg continue)" --cancel-button "$(msg cancel)" --inputbox "$1" 12 76 "$2"
    else printf '\n%s [%s] ' "$1" "$2" >/dev/tty; read -r a </dev/tty; echo "${a:-$2}"; fi
  }
  ask_check() {   # ask_check TEXT tag label on|off ...  → selected tags, comma separated
    local text="$1"; shift
    if [ $HAVE_WT = 1 ]; then
      local n=$(( $# / 3 )) r
      r=$(wt --title "$(msg title)" --ok-button "$(msg continue)" --cancel-button "$(msg cancel)" --separate-output \
            --checklist "$text"$'\n\n'"$(msg hint_multi_tty)" 20 76 "$n" "$@") || return 1
      echo "$r" | paste -sd, -
    else
      local out=""; printf '\n%s\n' "$text" >/dev/tty
      while [ $# -ge 3 ]; do
        printf '  %s? [%s] ' "$2" "$([ "$3" = on ] && echo Y/n || echo y/N)" >/dev/tty; read -r a </dev/tty
        if [[ "$a" == [yYjJ]* ]] || { [ -z "$a" ] && [ "$3" = on ]; }; then out="$out,$1"; fi; shift 3
      done; echo "${out#,}"
    fi
  }
  name_ok() { python3 -I -c 'import re, sys; sys.exit(0 if re.fullmatch(r"[\w .\x27()\-]{1,32}", sys.argv[1]) else 1)' "$1"; }
  bye() { clear 2>/dev/null >/dev/tty || true; echo "$(msg cancel)."; exit 1; }

  # 1. language
  if [ -z "$LANG_SET" ]; then
    if [ $HAVE_WT = 1 ]; then
      LG=$(wt --title "AirPi Receiver" --default-item "$LG" --nocancel --menu "Language / 语言 / Idioma / Sprache / Jazyk" 15 60 5 \
            en English zh "中文（简体）" es Español de Deutsch sk Slovenčina) || bye
    else
      printf '\nLanguage: 1) English 2) 中文 3) Español 4) Deutsch 5) Slovenčina [1] ' >/dev/tty; read -r a </dev/tty
      case "$a" in 2) LG=zh ;; 3) LG=es ;; 4) LG=de ;; 5) LG=sk ;; *) LG=en ;; esac
    fi
  fi
  # 2. welcome + disclaimer (must agree)
  ask_msg "$(msg welcome)"
  ask_yesno "$(msg disclaimer)" "$(msg agree)" "$(msg cancel)" || bye
  # 3. name
  if [ -z "$NAME" ]; then
    DEF=$(python3 -I -c 'import json;print(json.load(open("/var/lib/airpi/settings.json")).get("name","AirPi"))' 2>/dev/null || echo AirPi)
    while :; do
      NAME=$(ask_input "$(msg ask_name)" "$DEF") || bye
      name_ok "$NAME" && break
      ask_msg "1–32: A–Z 0–9 . ' ( ) -"
    done
  fi
  # 4. components
  if [ -z "$COMPONENTS" ]; then
    on() { [ -z "$OLD_FEAT" ] || [[ ",$OLD_FEAT," == *",$1,"* ]] && echo on || echo off; }
    while :; do
      COMPONENTS=$(ask_check "$(msg ask_features)" airplay "$(msg f_airplay)" "$(on airplay)" \
                     spotify "$(msg f_spotify)" "$(on spotify)" bluetooth "$(msg f_bluetooth)" "$(on bluetooth)") || bye
      [ -n "$COMPONENTS" ] && break
      ask_msg "$(msg need_one)"
    done
  fi
  # 5. extras – AI helper
  if [ -z "$AI" ]; then
    AI=$(ask_check "$(msg ask_extras)"$'\n\n'"$(msg ai_info)" claude "$(msg x_claude)" off codex "$(msg x_codex)" off) || bye
    AI=${AI:-none}
  fi
fi
COMPONENTS=${COMPONENTS:-${OLD_FEAT:-airplay,spotify,bluetooth}}
AI=${AI:-none}
has() { [[ ",$COMPONENTS," == *",$1,"* ]]; }
hasai() { [[ ",$AI," == *",$1,"* ]]; }
for c in ${COMPONENTS//,/ }; do case "$c" in airplay|spotify|bluetooth) ;; *) die "--components: unknown component $c" ;; esac; done
for c in ${AI//,/ }; do case "$c" in none|claude|codex) ;; *) die "--ai: use none, claude or codex" ;; esac; done
if [ "$AI" != none ]; then
  [ -n "$AI_USER" ] && [ "$AI_USER" != root ] && id "$AI_USER" >/dev/null 2>&1 \
    || die "--ai needs a normal user: add --user NAME (the user you log in with)"
fi
if [ -n "$NAME" ] && ! python3 -I -c 'import re, sys; sys.exit(0 if re.fullmatch(r"[\w .\x27()\-]{1,32}", sys.argv[1]) else 1)' "$NAME"; then
  die "--name: 1–32 characters (letters, digits, space . ' ( ) -)"
fi
FEAT_LIST=$(for c in airplay spotify bluetooth; do if has $c; then msg "f_$c" | sed 's/ – .*//'; fi; done | paste -sd, - | sed 's/,/, /g')
AI_LIST=$(hasai claude && printf 'Claude Code'; hasai claude && hasai codex && printf ', '; hasai codex && printf 'Codex'; true)
if [ $WIZARD = 1 ]; then
  MINS=10; has airplay && MINS=45
  ask_yesno "$(msg summary target="$(hostname)" name="${NAME:-AirPi}" features="$FEAT_LIST" extras="${AI_LIST:-$(msg none)}" mins="$MINS")" \
    "$(msg install)" "$(msg cancel)" || bye
  clear 2>/dev/null >/dev/tty || true
fi

# text shown at the end (in the chosen language)
done_text() {
  local ip name howto
  ip=$(hostname -I | awk '{print $1}')
  name=$(python3 -I -c 'import json;print(json.load(open("/var/lib/airpi/settings.json")).get("name","AirPi"))' 2>/dev/null || echo AirPi)
  howto=$(for c in airplay spotify bluetooth; do if has $c; then msg "howto_$c" name="$name"; fi; done)
  [ "$AI" != none ] && howto="$howto
$(msg ai_howto)"
  msg done_pi name="$name" url="http://$ip/" howto="$howto" coffee="$SUPPORT_URL"
}
reboot_end() {
  if [ "$REBOOT" = ask ]; then
    if [ $YES = 1 ]; then REBOOT=yes
    elif [ $WIZARD = 1 ]; then
      if ask_yesno "$(done_text)

$(msg reboot_q)" "$(msg continue)" "$(msg later)"; then REBOOT=yes; else REBOOT=no; fi
      clear 2>/dev/null >/dev/tty || true; printf '\n%s\n\n' "$(done_text)"
    else REBOOT=no; fi
  fi
  if [ "$REBOOT" = yes ]; then
    echo "  Rebooting in 5 s – everything is ready about a minute later."
    systemd-run --quiet --on-active=5 systemctl reboot
  else
    [ "${NEED_REBOOT:-0}" = 1 ] && warn "A reboot is required to enable the audio output: sudo reboot" \
      || echo "  A reboot is recommended (sudo reboot), but everything is already running."
  fi
}

# ------------------------------------------------------------ background mode: survives a dropped SSH connection
if { [ $DETACH = 1 ] || [ $WIZARD = 1 ]; } && [ -z "${AIRPI_DETACHED:-}" ] && [ -d /run/systemd/system ]; then
  LOG=/var/log/airpi-install.log
  systemctl is-active -q airpi-install 2>/dev/null && die "Another installation is running (log: $LOG)."
  systemctl reset-failed airpi-install 2>/dev/null || true
  CHILD=(--yes --no-reboot --lang "$LG" --name "$NAME" --components "$COMPONENTS" --ai "$AI" --user "$AI_USER")
  [ -n "$NEW_HOSTNAME" ] && CHILD+=(--hostname "$NEW_HOSTNAME")
  [ $FORCE = 1 ] && CHILD+=(--force)
  systemd-run --quiet --unit=airpi-install --collect --setenv=AIRPI_DETACHED=1 --setenv=AIRPI_COLOR=1 \
    --setenv=SUDO_UID="${SUDO_UID:-}" --setenv=SUDO_USER="${SUDO_USER:-}" \
    -p StandardOutput=truncate:$LOG -p StandardError=inherit bash "$D/install.sh" "${CHILD[@]}" \
    || die "Could not start the installation."
  echo "The installation runs in the background – if this window closes, it continues. Log: $LOG"
  sleep 1; tail -n +1 -F $LOG 2>/dev/null & TP=$!
  while systemctl is-active -q airpi-install 2>/dev/null; do sleep 2; done
  sleep 1; kill $TP 2>/dev/null || true; wait $TP 2>/dev/null || true
  if ! grep -q '^AIRPI-RESULT ok' $LOG; then
    [ $WIZARD = 1 ] && ask_msg "$(msg install_fail)"
    die "Installation failed – see $LOG"
  fi
  grep -q '^NEED-REBOOT' $LOG && NEED_REBOOT=1
  reboot_end
  exit 0
fi

printf '%s\n' "${B}AirPi Receiver $VERSION${N} – AirPlay 2 · Spotify Connect · Bluetooth for the Raspberry Pi 3.5 mm jack"
echo "  Components: $COMPONENTS   AI helper: $AI   Language: $LG"

# ------------------------------------------------------------ 1. checks
step "Checking the system"
# read os-release in a subshell (it would overwrite our NAME and VERSION variables)
eval "$(. /etc/os-release; printf 'OS_ID=%q OS_LIKE=%q OS_VER=%q OS_CODENAME=%q OS_PRETTY=%q' \
  "${ID:-}" "${ID_LIKE:-}" "${VERSION_ID:-0}" "${VERSION_CODENAME:-}" "${PRETTY_NAME:-unknown}")"
ARCH=$(dpkg --print-architecture)
MODEL=$(tr -d '\0' < /proc/device-tree/model 2>/dev/null || echo "unknown")
echo "  $OS_PRETTY, $ARCH, $MODEL"
if [ "$OS_ID" != debian ] && [ "$OS_ID" != raspbian ] && [[ " $OS_LIKE " != *" debian "* ]]; then
  [ $FORCE = 1 ] || die "Raspberry Pi OS (Debian) is required. Use --force to try anyway."
fi
if [ "${OS_VER%%.*}" -lt 13 ] 2>/dev/null; then
  [ $FORCE = 1 ] || die "Raspberry Pi OS based on Debian 13 \"trixie\" or newer is required (this is ${OS_CODENAME:-?}).
  Flash a current Raspberry Pi OS Lite with Raspberry Pi Imager, or use --force to try anyway."
fi
[[ "$MODEL" == *"Raspberry Pi"* ]] || warn "This does not look like a Raspberry Pi – continuing anyway."
[[ "$MODEL" == *"Raspberry Pi 5"* ]] && warn "The Raspberry Pi 5 has no 3.5 mm audio jack – AirPi Receiver needs one (Pi 3 / Pi 4)."
FREE_MB=$(df -Pm / | awk 'NR==2{print $4}')
[ "$FREE_MB" -ge 1500 ] || die "Not enough free space on the SD card (${FREE_MB} MB, need 1500 MB)."
NEED_REBOOT=0
if [ ! -e /proc/asound/Headphones ]; then
  CFG=/boot/firmware/config.txt; [ -f $CFG ] || CFG=/boot/config.txt
  if [ -f $CFG ] && ! grep -q '^dtparam=audio=on' $CFG; then
    cp -n $CFG $CFG.airpi-orig
    echo 'dtparam=audio=on' >> $CFG
    warn "analogue audio was disabled – enabled it in $CFG (active after the reboot)"
    NEED_REBOOT=1
  else
    warn "the 3.5 mm audio output (ALSA card \"Headphones\") was not found"
  fi
fi
ok "system OK"

# ------------------------------------------------------------ 2. packages
step "Installing packages (a few minutes)"
export DEBIAN_FRONTEND=noninteractive
APT=(apt-get -y -q -o Dpkg::Options::=--force-confold -o Dpkg::Options::=--force-confdef)
apt-get update -q >/dev/null || die "apt-get update failed – is the Pi connected to the internet?"
"${APT[@]}" install --no-install-recommends curl ca-certificates gnupg >/dev/null
PKGS=(alsa-utils python3 python3-dbus python3-gi avahi-daemon avahi-utils libnss-mdns iw rfkill git)
if has spotify; then
  # Spotify Connect: raspotify (librespot), packaged by its author at https://dtcooper.github.io/raspotify
  curl -fsSL https://dtcooper.github.io/raspotify/key.asc -o /usr/share/keyrings/raspotify_key.asc \
    || die "Could not download the raspotify repository key."
  echo 'deb [signed-by=/usr/share/keyrings/raspotify_key.asc] https://dtcooper.github.io/raspotify raspotify main' \
    > /etc/apt/sources.list.d/raspotify.list
  apt-get update -q >/dev/null
  PKGS+=(raspotify)
fi
has bluetooth && PKGS+=(bluez bluez-alsa-utils gcc libc6-dev)
has airplay && PKGS+=(build-essential autoconf automake libtool pkg-config xxd systemd-dev
      libpopt-dev libconfig-dev libasound2-dev libavahi-client-dev libssl-dev libsoxr-dev libplist-dev libplist-utils
      libsodium-dev libavutil-dev libavcodec-dev libavformat-dev libswresample-dev uuid-dev libgcrypt20-dev
      libmosquitto-dev libsndfile1-dev)
"${APT[@]}" install --no-install-recommends "${PKGS[@]}" || die "Package installation failed."
ok "packages installed"

# ------------------------------------------------------------ 3. AirPlay 2 (built from source)
step "AirPlay 2: nqptp $NQPTP_VERSION + shairport-sync $SHAIRPORT_VERSION"
mkdir -p /var/lib/airpi
if ! has airplay; then
  ok "skipped (not selected)"
else
  BUILT=/var/lib/airpi/built-versions
  WANT="nqptp=$NQPTP_VERSION shairport-sync=$SHAIRPORT_VERSION"
  getent group shairport-sync >/dev/null || groupadd --system shairport-sync
  id shairport-sync >/dev/null 2>&1 || useradd --system --gid shairport-sync --no-create-home \
    --home-dir /nonexistent --shell /usr/sbin/nologin shairport-sync
  usermod -aG audio shairport-sync
  if [ "$(cat $BUILT 2>/dev/null)" = "$WANT" ] && [ -x /usr/local/bin/nqptp ] && /usr/local/bin/shairport-sync -V >/dev/null 2>&1; then
    ok "already built ($(/usr/local/bin/shairport-sync -V 2>&1 | head -1))"
  else
    echo "  Compiling – about 15 min on a Pi 4, up to 45 min on a Pi 3. Go and get a coffee ☕"
    S=/usr/local/src/airpi-build; rm -rf $S; mkdir -p $S
    J=$(nproc); [ "$J" -gt 3 ] && J=3
    git clone -q --depth 1 --branch "$NQPTP_VERSION" https://github.com/mikebrady/nqptp.git $S/nqptp \
      || die "Could not download nqptp $NQPTP_VERSION."
    git clone -q --depth 1 --branch "$SHAIRPORT_VERSION" https://github.com/mikebrady/shairport-sync.git $S/shairport-sync \
      || die "Could not download shairport-sync $SHAIRPORT_VERSION."
    # the default versions must be exactly the commits we tested (a tag on GitHub could be moved)
    for x in "nqptp NQPTP_SHA_${NQPTP_VERSION//./_}" "shairport-sync SHAIRPORT_SHA_${SHAIRPORT_VERSION//./_}"; do
      read -r src var <<< "$x"; want="${!var:-}"
      [ -z "$want" ] || [ "$(git -C "$S/$src" rev-parse HEAD)" = "$want" ] \
        || die "$src: the downloaded source is not the expected version (security check) – try again later."
    done
    ( cd $S/nqptp && autoreconf -fi && ./configure --with-systemd-startup && make -j"$J" && make install ) \
      > $S/nqptp.log 2>&1 || die "Building nqptp failed – see $S/nqptp.log"
    ok "nqptp built"
    ( cd $S/shairport-sync && autoreconf -fi && ./configure --sysconfdir=/etc --with-alsa --with-soxr --with-avahi \
        --with-ssl=openssl --with-systemd-startup --with-airplay-2 --with-ffmpeg --with-metadata --with-metadata-pipe \
        --with-mqtt-client --with-convolution && make -j"$J" && make install ) \
      > $S/shairport-sync.log 2>&1 || die "Building shairport-sync failed – see $S/shairport-sync.log"
    echo "$WANT" > $BUILT
    rm -rf $S/nqptp $S/shairport-sync
    ok "$(/usr/local/bin/shairport-sync -V 2>&1 | head -1)"
  fi
fi

# ------------------------------------------------------------ 4. users
step "Users"
id airpi >/dev/null 2>&1 || useradd --system --user-group --no-create-home --home-dir /nonexistent \
  --shell /usr/sbin/nologin airpi
usermod -aG audio,video airpi
getent group bluetooth >/dev/null && usermod -aG bluetooth airpi
ok "airpi (web page and helpers, unprivileged)"

# ------------------------------------------------------------ 5. files
step "Installing AirPi Receiver files"
systemctl stop airpi-guard 2>/dev/null || true          # no repairs while we install
LIST=/var/lib/airpi/installed-files; : > $LIST.new
# keep a user's own ALSA config (restored by airpi-uninstall)
if [ -f /etc/asound.conf ] && [ ! -f /etc/asound.conf.airpi-orig ] && ! grep -q 'AirPi Receiver' /etc/asound.conf; then
  cp /etc/asound.conf /etc/asound.conf.airpi-orig
fi
T=$(mktemp); cp "$D/rootfs/etc/sudoers.d/airpi-web" "$T"
visudo -cqf "$T" || die "sudoers file failed validation"; rm -f "$T"
while IFS= read -r -d '' f; do
  rel=${f#"$D/rootfs"}
  case "$rel" in
    */__pycache__/*|*.pyc) continue ;;                         # leftovers, never installed
    /etc/systemd/system/bluetooth.service.d/50-airpi-noinput.conf)
      [ -x /usr/libexec/bluetooth/bluetoothd ] || continue      # the drop-in names this path
      mode=0644 ;;
    /usr/local/sbin/*|/usr/local/bin/*) mode=0755 ;;
    /usr/local/lib/airpi/*.py) mode=0644 ;;
    /usr/local/lib/airpi/*) mode=0755 ;;
    /etc/sudoers.d/*) mode=0440 ;;
    *) mode=0644 ;;
  esac
  install -D -o root -g root -m $mode "$f" "$rel"
  echo "$rel" >> $LIST.new
done < <(find "$D/rootfs" -type f -print0 | sort -z)
if has bluetooth; then
  gcc -O2 -Wall -o /usr/local/lib/airpi/bt-meter "$D/src/bt-meter.c" || die "Compiling the Bluetooth level meter failed."
  echo /usr/local/lib/airpi/bt-meter >> $LIST.new
fi
install -D -m 0644 "$D/VERSION" /opt/airpi/VERSION
install -D -m 0644 "$D/assistant/CLAUDE.md" /opt/airpi/assistant/CLAUDE.md
printf '{"repo": "%s", "support": "%s"}\n' "$REPO_URL" "$SUPPORT_URL" > /opt/airpi/links.json
install -m 0755 "$D/uninstall.sh" /usr/local/sbin/airpi-uninstall
printf '%s\n' /opt/airpi/VERSION /opt/airpi/assistant/CLAUDE.md /opt/airpi/links.json /usr/local/sbin/airpi-uninstall >> $LIST.new
mv $LIST.new $LIST
ok "$(wc -l < $LIST) files"

# ------------------------------------------------------------ 6. configuration
step "Configuration"
# state + settings (airpi-apply validates settings.json and turns it into config files)
# /var/lib/airpi belongs to root; the web page (user airpi) may only write to /var/lib/airpi/web
chown root:root /var/lib/airpi; chmod 0755 /var/lib/airpi; chmod g-s /var/lib/airpi
install -d -o airpi -g airpi -m 0755 /var/lib/airpi/web
python3 -I - "$COMPONENTS" > /var/lib/airpi/features.json <<'PY'
import json, sys
sel = sys.argv[1].split(",")
print(json.dumps({k: k in sel for k in ("airplay", "spotify", "bluetooth")}))
PY
chmod 0644 /var/lib/airpi/features.json
SET=/var/lib/airpi/settings.json
[ -f $SET ] || echo '{}' > $SET
python3 -I - "$SET" "$NAME" "$LG" <<'PY'
import json, sys
path, name, lang = sys.argv[1:4]
s = json.load(open(path))
if name: s["name"] = name
s["language"] = lang
json.dump(s, open(path, "w"), ensure_ascii=False, indent=1)
PY
chown root:airpi $SET; chmod 0640 $SET          # contains the ntfy topic
if has bluetooth; then
  # Bluetooth: speaker class, always discoverable/pairable, reconnect known devices, power on at boot
  BT=/etc/bluetooth/main.conf
  [ -f $BT.airpi-orig ] || cp $BT $BT.airpi-orig
  python3 -I - "$BT" <<'PY'
import re, sys
path = sys.argv[1]
want = {"General": {"Name": "AirPi", "Class": "0x240414", "DiscoverableTimeout": "0", "PairableTimeout": "0",
                    "AlwaysPairable": "true", "JustWorksRepairing": "always", "FastConnectable": "true"},
        "Policy": {"AutoEnable": "true"}}
lines = open(path).read().split("\n")
for sec, kv in want.items():
    try:
        start = lines.index(f"[{sec}]")
    except ValueError:
        lines += ["", f"[{sec}]"]; start = len(lines) - 1
    end = next((i for i in range(start + 1, len(lines)) if lines[i].startswith("[")), len(lines))
    for k, v in kv.items():
        rx = re.compile(rf"^\s*{k}\s*=")
        idx = next((i for i in range(start + 1, end) if rx.match(lines[i])), None)
        if idx is not None:
            if k != "Name":                      # the name is managed by airpi-apply
                lines[idx] = f"{k} = {v}"
        else:
            lines.insert(start + 1, f"{k} = {v}"); end += 1
open(path, "w").write("\n".join(lines))
PY
  rfkill unblock bluetooth 2>/dev/null || true
fi
if has spotify; then
  [ -f /etc/raspotify/conf.airpi-orig ] || cp /etc/raspotify/conf /etc/raspotify/conf.airpi-orig 2>/dev/null || true
fi
if [ -n "$NEW_HOSTNAME" ] && [ "$NEW_HOSTNAME" != "$(hostname)" ]; then
  [[ "$NEW_HOSTNAME" =~ ^[a-zA-Z0-9-]{1,63}$ ]] || die "Invalid hostname: $NEW_HOSTNAME"
  hostnamectl set-hostname "$NEW_HOSTNAME"
  sed -i "s/^127\.0\.1\.1.*/127.0.1.1\t$NEW_HOSTNAME/" /etc/hosts
  ok "hostname $NEW_HOSTNAME"
fi
systemd-tmpfiles --create /etc/tmpfiles.d/airpi.conf
sysctl -q --system >/dev/null 2>&1 || true
mkdir -p /var/log/journal && systemctl restart systemd-journald
systemctl is-active -q NetworkManager && nmcli general reload conf 2>/dev/null || true
iw dev wlan0 set power_save off 2>/dev/null || true
if [ ! -f /var/lib/airpi/installed ] && [ -e /proc/asound/Headphones ]; then
  amixer -q -c Headphones sset PCM -- 0dB unmute 2>/dev/null || true     # sources control their own volume
  alsactl store 2>/dev/null || true
fi
ok "settings, Wi-Fi, logs, audio"

# ------------------------------------------------------------ 7. services
step "Starting services"
UNITS=(avahi-daemon airpi-web airpi-arbiter airpi-wifi-watchdog airpi-guard airpi-boot-report)
OFF=()
U_AIRPLAY=(nqptp shairport-sync); U_SPOTIFY=(raspotify)
U_BT=(bluealsa bluealsa-aplay airpi-bt-agent airpi-bt-idle airpi-bt-volume)
if has airplay; then UNITS+=("${U_AIRPLAY[@]}"); else OFF+=("${U_AIRPLAY[@]}"); fi
if has spotify; then UNITS+=("${U_SPOTIFY[@]}"); else OFF+=("${U_SPOTIFY[@]}"); fi
if has bluetooth; then UNITS+=(bluetooth "${U_BT[@]}"); else OFF+=("${U_BT[@]}"); fi
systemctl daemon-reload
for u in "${OFF[@]}"; do      # components that were not selected (or were deselected now)
  systemctl list-unit-files "$u.service" >/dev/null 2>&1 && systemctl disable --now "$u" >/dev/null 2>&1 || true
done
systemctl enable "${UNITS[@]}" 2>&1 | grep -v '^Created symlink' || true
r=$(/usr/local/sbin/airpi-apply 2>&1) && ok "settings applied" || warn "airpi-apply: $r"
rm -f /var/lib/airpi/last-guard-reboot /var/lib/airpi/last-wifi-reboot
systemctl restart avahi-daemon || true
has bluetooth && { systemctl restart bluetooth || true; sleep 2; }
START=()
for u in "${UNITS[@]}"; do case "$u" in avahi-daemon|bluetooth|airpi-boot-report) ;; *) START+=("$u") ;; esac; done
systemctl restart "${START[@]}" 2>/dev/null || warn "some services did not start yet (fine before the reboot)"
echo "$VERSION $(date -Is)" > /var/lib/airpi/installed
ok "services enabled and started"

# ------------------------------------------------------------ 8. AI helper (optional)
step "AI helper"
if [ "$AI" = none ]; then
  ok "skipped (not selected)"
else
  for a in claude codex; do
    hasai $a || continue
    /usr/local/sbin/airpi-install-ai $a "$AI_USER" && ok "$a for $AI_USER – log in with: airpi-ai" \
      || warn "$a could not be installed – try later: sudo airpi-install-ai $a $AI_USER"
  done
fi

# ------------------------------------------------------------ 9. done
step "Done"
printf '\n%s\n\n' "$(done_text)" | sed 's/^/  /'
[ $NEED_REBOOT = 1 ] && echo "NEED-REBOOT"
echo "AIRPI-RESULT ok"            # machine-readable line for the wizard / Mac installer
reboot_end
