#!/bin/bash
# AirPi Receiver – installer for macOS. Step-by-step dialogs, nothing is installed on the Mac.
#
# Start it in one of two ways:
#   • Terminal (easiest):  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Alanes451/airpi-receiver/main/Install-AirPi.command)"
#   • or double-click this file in the downloaded folder (if macOS blocks it: System Settings → Privacy & Security
#     → "Open Anyway", see README).
#
# Security: the password is kept only in memory while the installer runs. It is never written to a log,
# never put on a command line, and only reaches the Raspberry Pi through the encrypted SSH connection.
RAW="https://raw.githubusercontent.com/Alanes451/airpi-receiver/main"
SUPPORT_URL="https://buymeacoffee.com/alanes"
TITLE="AirPi Receiver"
B=$'\e[1m'; C=$'\e[1;36m'; G=$'\e[32m'; N=$'\e[0m'
MY_TTY=$(tty 2>/dev/null)

# folder of this script (double-click) – or nothing when started through curl
DIR=""; case "$0" in */*) d=$(cd "$(dirname "$0")" 2>/dev/null && pwd); [ -f "$d/install.sh" ] && [ -d "$d/rootfs" ] && DIR=$d ;; esac

TMPD=$(mktemp -d /tmp/airpi.XXXXXX) || exit 1           # mode 700, removed at the end
cleanup() { ssh -O exit -o ControlPath="$TMPD/ssh" x >/dev/null 2>&1; rm -rf "$TMPD"; }
trap cleanup EXIT
trap 'exit 130' INT TERM

# ---------------------------------------------------------------- translations
TSV="$DIR/i18n/installer.tsv"
if [ -z "$DIR" ] || [ ! -f "$TSV" ]; then
  TSV="$TMPD/installer.tsv"
  curl -fsSL "$RAW/i18n/installer.tsv" -o "$TSV" || { echo "Cannot download AirPi Receiver – check the internet connection."; exit 1; }
fi
LG=en
case "$(defaults read -g AppleLanguages 2>/dev/null | sed -n 2p | tr -d ' "')" in
  zh*) LG=zh ;; es*) LG=es ;; de*) LG=de ;; sk*|cs*) LG=sk ;;
esac
lcol() { case "$LG" in zh) echo 3 ;; es) echo 4 ;; de) echo 5 ;; sk) echo 6 ;; *) echo 2 ;; esac; }
msg() {   # msg KEY [name=value ...]
  awk -F'\t' '
    function rep(s, p, v,   o, i) { o = ""; while ((i = index(s, p)) > 0) { o = o substr(s, 1, i - 1) v; s = substr(s, i + length(p)) } return o s }
    BEGIN { k = ARGV[1]; c = ARGV[2]; n = 0
            for (i = 4; i < ARGC; i++) { j = index(ARGV[i], "="); ks[n] = substr(ARGV[i], 1, j - 1); vs[n] = substr(ARGV[i], j + 1); n++; ARGV[i] = "" }
            ARGV[1] = ""; ARGV[2] = "" }
    $1 == k { s = ($c != "") ? $c : $2; gsub(/\\n/, "\n", s); for (j = 0; j < n; j++) s = rep(s, "{" ks[j] "}", vs[j]); print s; exit }
  ' "$1" "$(lcol)" "$TSV" "${@:2}"
}

# ---------------------------------------------------------------- dialogs (AppleScript; texts are passed as arguments)
dialog() {   # dialog ICON(note|caution) TEXT BUTTON... → name of the pressed button (last = default)
  osascript - "$TITLE" "$@" <<'AS' 2>/dev/null
on run argv
  set t to item 1 of argv
  set ic to item 2 of argv
  set txt to item 3 of argv
  set btns to items 4 thru -1 of argv
  try
    if ic is "caution" then
      set r to display dialog txt with title t buttons btns default button (count of btns) with icon caution
    else
      set r to display dialog txt with title t buttons btns default button (count of btns) with icon note
    end if
    return button returned of r
  on error
    return ""
  end try
end run
AS
}
input() {    # input TEXT DEFAULT [hidden] → typed text; fails when cancelled
  osascript - "$TITLE" "$1" "$2" "${3:-}" "$(msg cancel)" "$(msg continue)" <<'AS' 2>/dev/null
on run argv
  set {t, txt, def, hid, b1, b2} to argv
  if hid is "hidden" then
    set r to display dialog txt with title t default answer def buttons {b1, b2} default button 2 cancel button 1 with icon note with hidden answer
  else
    set r to display dialog txt with title t default answer def buttons {b1, b2} default button 2 cancel button 1 with icon note
  end if
  return text returned of r
end run
AS
}
choose() {   # choose PROMPT CANCEL-LABEL EMPTY-OK(0|1) DEFAULT-KEYS key label [key label ...] → "key,key,"; fails when cancelled
  osascript - "$TITLE" "$(msg continue)" "$@" <<'AS' 2>/dev/null
on run argv
  set t to item 1 of argv
  set okb to item 2 of argv
  set p to item 3 of argv
  set cb to item 4 of argv
  set emptyOK to (item 5 of argv) is "1"
  set defs to "," & (item 6 of argv) & ","
  set keyList to {}
  set labelList to {}
  set defList to {}
  set i to 7
  repeat while i < (count of argv)
    set end of keyList to item i of argv
    set end of labelList to item (i + 1) of argv
    if defs contains ("," & (item i of argv) & ",") then set end of defList to item (i + 1) of argv
    set i to i + 2
  end repeat
  if emptyOK then
    set r to choose from list labelList with title t with prompt p default items defList OK button name okb cancel button name cb with multiple selections allowed and empty selection allowed
  else
    set r to choose from list labelList with title t with prompt p default items defList OK button name okb cancel button name cb with multiple selections allowed
  end if
  if r is false then error number -128
  set out to ""
  repeat with s in r
    repeat with j from 1 to count of labelList
      if (item j of labelList) is (contents of s) then set out to out & (item j of keyList) & ","
    end repeat
  end repeat
  return out
end run
AS
}
notify() { osascript -e 'on run argv' -e 'display notification (item 2 of argv) with title (item 1 of argv) sound name "Glass"' \
             -e 'end run' "$TITLE" "$1" >/dev/null 2>&1; }
close_window() {   # close this Terminal window when the installer ends
  [ -n "$MY_TTY" ] || return 0
  nohup /bin/sh -c "sleep 1; osascript -e 'tell application \"Terminal\"' -e 'repeat with w in windows' \
    -e 'if (tty of tabs of w) contains \"$MY_TTY\" then close w' -e 'end repeat' -e 'end tell'" >/dev/null 2>&1 &
}
bye() { echo "$(msg cancel)."; close_window; exit 1; }
say() { printf '%s\n' "$*"; }

clear
cat <<EOF
${C}
     _    _      ____  _   ____               _
    / \\  (_)_ __|  _ \\(_) |  _ \\ ___  ___ ___(_)_   _____ _ __
   / _ \\ | | '__| |_) | | | |_) / _ \\/ __/ _ \\ \\ \\ / / _ \\ '__|
  / ___ \\| | |  |  __/| | |  _ <  __/ (_|  __/ |\\ V /  __/ |
 /_/   \\_\\_|_|  |_|   |_| |_| \\_\\___|\\___\\___|_| \\_/ \\___|_|
${N}
  ${B}AirPlay 2 · Spotify Connect · Bluetooth${N}

EOF

# ---------------------------------------------------------------- 1. language, welcome, disclaimer
case "$LG" in zh) DEFL="中文" ;; es) DEFL="Español" ;; de) DEFL="Deutsch" ;; sk) DEFL="Slovenčina" ;; *) DEFL="English" ;; esac
LSEL=$(osascript - "$TITLE" "$DEFL" <<'AS' 2>/dev/null
on run argv
  set r to choose from list {"English", "中文", "Español", "Deutsch", "Slovenčina"} with title (item 1 of argv) with prompt "Language / 语言 / Idioma / Sprache / Jazyk" default items {item 2 of argv}
  if r is false then error number -128
  return item 1 of r
end run
AS
) || bye
case "$LSEL" in "中文") LG=zh ;; "Español") LG=es ;; "Deutsch") LG=de ;; "Slovenčina") LG=sk ;; *) LG=en ;; esac

[ "$(dialog note "$(msg welcome)

$(msg mac_note)" "$(msg cancel)" "$(msg continue)")" = "$(msg continue)" ] || bye
[ "$(dialog caution "$(msg disclaimer)" "$(msg cancel)" "$(msg agree)")" = "$(msg agree)" ] || bye

# ---------------------------------------------------------------- 2. connect (address, user, password)
KH="$HOME/.ssh/airpi_known_hosts"; mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
printf '#!/bin/sh\ncat "%s/pw" 2>/dev/null\n' "$TMPD" > "$TMPD/askpass"; chmod 700 "$TMPD/askpass"
export SSH_ASKPASS="$TMPD/askpass" SSH_ASKPASS_REQUIRE=force DISPLAY="${DISPLAY:-:0}"
SSHO=(-o ControlMaster=auto -o ControlPath="$TMPD/ssh" -o ControlPersist=3600 -o UserKnownHostsFile="$KH"
      -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o ServerAliveInterval=15 -o NumberOfPasswordPrompts=1)
# the password file exists only for the moment ssh needs it (when no connection is open yet)
sshc() {
  local rc
  ssh -O check "${SSHO[@]}" "$T" >/dev/null 2>&1 || ( umask 077; printf '%s\n' "$PW" > "$TMPD/pw" )
  ssh "${SSHO[@]}" "$T" "$@"; rc=$?
  rm -f "$TMPD/pw"; return $rc
}
HOST="airpi.local"; PIUSER="pi"; PW=""
while :; do
  HOST=$(input "$(msg ask_host)" "$HOST") || bye
  HOST=$(printf '%s' "$HOST" | tr -d '[:space:]'); HOST=${HOST#*://}; HOST=${HOST%%/*}
  PIUSER=$(input "$(msg ask_user)" "$PIUSER") || bye
  PIUSER=$(printf '%s' "$PIUSER" | tr -d '[:space:]')
  PW=$(input "$(msg ask_pass user="$PIUSER")" "" hidden) || bye
  T="$PIUSER@$HOST"
  if ! [[ "$HOST" =~ ^[A-Za-z0-9.:-]+$ ]] || ! [[ "$PIUSER" =~ ^[a-z_][a-z0-9_-]*$ ]]; then
    [ "$(dialog caution "$(msg conn_fail target="$T" err="?")" "$(msg cancel)" "$(msg retry)")" = "$(msg retry)" ] || bye
    continue
  fi
  say "$(msg connecting target="$T")"
  ssh -O exit "${SSHO[@]}" "$T" >/dev/null 2>&1
  out=$(sshc 'echo ok' 2>&1 </dev/null)
  if printf '%s' "$out" | grep -q 'REMOTE HOST IDENTIFICATION HAS CHANGED'; then
    [ "$(dialog caution "$(msg hostkey_changed)" "$(msg cancel)" "$(msg continue)")" = "$(msg continue)" ] || bye
    ssh-keygen -R "$HOST" -f "$KH" >/dev/null 2>&1
    out=$(sshc 'echo ok' 2>&1 </dev/null)
  fi
  if [ "$(printf '%s' "$out" | tail -1)" = ok ]; then
    # the same password must also work for sudo (administrator rights on the Pi)
    if printf '%s\n' "$PW" | sshc "sudo -S -p '' true" >/dev/null 2>&1; then break; fi
    out="sudo: wrong password, or $PIUSER is not an administrator"
  fi
  [ "$(dialog caution "$(msg conn_fail target="$T" err="$(printf '%s' "$out" | tail -2 | cut -c1-200)")" \
       "$(msg cancel)" "$(msg retry)")" = "$(msg retry)" ] || bye
done
printf '  %s✔%s %s\n' "$G" "$N" "$(msg connected)"
INFO=$(sshc 'tr -d "\0" < /proc/device-tree/model 2>/dev/null; echo; cat /var/lib/airpi/built-versions 2>/dev/null; echo;
  python3 -c "import json;print(json.load(open(\"/var/lib/airpi/settings.json\")).get(\"name\",\"\"))" 2>/dev/null; echo' </dev/null 2>/dev/null)
MODEL=$(printf '%s\n' "$INFO" | sed -n 1p); BUILT=$(printf '%s\n' "$INFO" | sed -n 2p); OLDNAME=$(printf '%s\n' "$INFO" | sed -n 3p)
say "  $MODEL"

# ---------------------------------------------------------------- 3. name, components, extras
NAME=${OLDNAME:-AirPi}
while :; do
  NAME=$(input "$(msg ask_name)" "$NAME") || bye
  NAME=$(printf '%s' "$NAME" | LC_ALL=C tr -d '\000-\037!"#$%&*+,/:;<=>?@[\\]^`{|}~' | sed 's/^ *//; s/ *$//')
  # the Pi checks the name with the same rule as the web page (1–32 letters, digits, space . ' ( ) -)
  printf '%s' "$NAME" | sshc 'python3 -c "import re,sys; s=sys.stdin.read(); sys.exit(0 if re.fullmatch(r\"[\w .\x27()\-]{1,32}\", s) else 1)"' \
    2>/dev/null && break
  dialog caution "$(msg ask_name)

1–32: A–Z 0–9 . ' ( ) -" "$(msg retry)" >/dev/null
done
COMP=$(choose "$(msg ask_features)

$(msg hint_multi_mac)" "$(msg cancel)" 0 "airplay,spotify,bluetooth" \
  airplay "$(msg f_airplay)" spotify "$(msg f_spotify)" bluetooth "$(msg f_bluetooth)") || bye
COMP=${COMP%,}
AI=$(choose "$(msg ask_extras)

$(msg ai_info)

$(msg hint_multi_mac)" "$(msg skip)" 1 "" claude "$(msg x_claude)" codex "$(msg x_codex)") || AI=""
AI=${AI%,}; AI=${AI:-none}

has() { case ",$COMP," in *",$1,"*) return 0 ;; esac; return 1; }
FEAT=""; for c in airplay spotify bluetooth; do has $c && FEAT="$FEAT, $(msg f_$c | sed 's/ – .*//')"; done; FEAT=${FEAT#, }
case "$AI" in none) EXTRAS=$(msg none) ;; claude) EXTRAS="Claude Code" ;; codex) EXTRAS="Codex" ;; *) EXTRAS="Claude Code, Codex" ;; esac
MINS=10
if has airplay && [ -z "$BUILT" ]; then case "$MODEL" in *"Pi 3"*) MINS=45 ;; *) MINS=20 ;; esac; fi
[ "$(dialog note "$(msg summary target="$T" name="$NAME" features="$FEAT" extras="$EXTRAS" mins="$MINS")" \
     "$(msg cancel)" "$(msg install)")" = "$(msg install)" ] || bye

# ---------------------------------------------------------------- 4. install (runs on the Pi as a background service)
notify "$(msg installing)"
say; say "${B}$(msg installing)${N}"; say
caffeinate -i -w $$ >/dev/null 2>&1 &          # keep the Mac awake while installing
NAME64=$(printf '%s' "$NAME" | base64 | tr -d '\n')
ARGS="--yes --detach --no-reboot --lang $LG --components $COMP --ai $AI --user $PIUSER --name \"\$(echo $NAME64 | base64 -d)\""
if [ -n "$DIR" ]; then       # from the downloaded folder: copy it to the Pi
  COPYFILE_DISABLE=1 tar -C "$DIR" --exclude .git --exclude '.DS_Store' -czf - . \
    | sshc 'rm -rf ~/airpi-receiver && mkdir -p ~/airpi-receiver && tar --warning=no-unknown-keyword -xzf - -C ~/airpi-receiver' \
    || { dialog caution "$(msg install_fail)" "$(msg close)" >/dev/null; close_window; exit 1; }
  RUN="cd ~/airpi-receiver && sudo -S -p '' bash ./install.sh $ARGS"
else                          # otherwise the Pi downloads it from GitHub
  RUN="T=\$(mktemp -d) && cd \"\$T\" && { curl -fsSL $RAW/install.sh -o install.sh || wget -qO install.sh $RAW/install.sh; } && sudo -S -p '' bash ./install.sh $ARGS"
fi
printf '%s\n' "$PW" | sshc "$RUN"
rc=$?
if [ $rc -ne 0 ]; then
  if [ $rc -eq 255 ]; then    # connection lost – the installation keeps running on the Pi
    dialog caution "$(msg not_ready url="http://$HOST/")" "$(msg close)" >/dev/null
  else
    dialog caution "$(msg install_fail)" "$(msg close)" >/dev/null
  fi
  unset PW; close_window; exit 1
fi

# ---------------------------------------------------------------- 5. reboot and wait
say; say "$(msg waiting_reboot)"
printf '%s\n' "$PW" | sshc "sudo -S -p '' systemd-run --quiet --on-active=2 systemctl reboot" >/dev/null 2>&1
unset PW
ssh -O exit "${SSHO[@]}" "$T" >/dev/null 2>&1
URL="http://$HOST/"
sleep 30
for _ in $(seq 1 40); do curl -fs -o /dev/null --max-time 4 "$URL" && break; sleep 5; done
if ! curl -fs -o /dev/null --max-time 4 "$URL"; then
  dialog caution "$(msg not_ready url="$URL")" "$(msg close)" >/dev/null; close_window; exit 0
fi

# ---------------------------------------------------------------- 6. done
printf '%s' "$URL" | pbcopy
notify "$(msg done_title)"
HOWTO=$(for c in airplay spotify bluetooth; do has $c && msg "howto_$c" name="$NAME"; done)
DONE="$(msg done_title)

$(msg "done" name="$NAME" url="$URL" howto="$HOWTO")"
say; say "$DONE"; say; say "☕ $SUPPORT_URL"
CB="$(msg coffee_btn)"
while :; do
  if [ -n "$CB" ]; then a=$(dialog note "$DONE" "$CB" "$(msg close)" "$(msg open_web)")
  else a=$(dialog note "$DONE" "$(msg close)" "$(msg open_web)"); fi
  if [ "$a" = "$(msg open_web)" ]; then open "$URL"; break
  elif [ -n "$CB" ] && [ "$a" = "$CB" ]; then
    [ "$(dialog note "$(msg coffee)" "$(msg later)" "$CB")" = "$CB" ] && open "$SUPPORT_URL"
    CB=""; continue
  else break; fi
done

# ---------------------------------------------------------------- 7. AI helper login (optional)
if [ "$AI" != none ]; then
  a=$(dialog note "$(msg ai_login ai="$EXTRAS")" "$(msg later)" "$(msg ai_login_btn)")
  if [ "$a" = "$(msg ai_login_btn)" ]; then
    L=$(mktemp /tmp/airpi-login.XXXXXX) && mv "$L" "$L.command" && L="$L.command"
    printf '#!/bin/bash\nrm -f "$0"\nssh -t -o UserKnownHostsFile=%q %q airpi-ai\n' "$KH" "$T" > "$L"
    chmod 700 "$L"; open -a Terminal "$L"
  else
    dialog note "$(msg ai_later target="$T")" "OK" >/dev/null
  fi
fi
close_window
exit 0
