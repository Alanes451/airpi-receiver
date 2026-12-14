#!/bin/bash
# Pre-publish check: make sure no personal data ends up in the repository.
# Looks for private IP addresses, MAC addresses, e-mail addresses, and any words listed (one per line)
# in a file OUTSIDE the repository: ${AIRPI_PRIVATE_WORDS:-~/.config/airpi-private-words}
# Exit code 0 = clean.
cd "$(dirname "$0")/.." || exit 2
WORDS="${AIRPI_PRIVATE_WORDS:-$HOME/.config/airpi-private-words}"
FILES=$( { git ls-files 2>/dev/null; git ls-files --others --exclude-standard 2>/dev/null; } | sort -u)
[ -n "$FILES" ] || FILES=$(find . -type f -not -path './.git/*' | sed 's|^\./||')
bad=0
hit() { echo "✘ $1"; echo "$2" | sed 's/^/    /' | head -20; bad=1; }
# private IPv4 addresses, except well-known examples/localhost
r=$(echo "$FILES" | xargs grep -nHoE '\b(10|192\.168|172\.(1[6-9]|2[0-9]|3[01]))\.[0-9]{1,3}(\.[0-9]{1,3})?\b' 2>/dev/null \
    | grep -vE ':192\.168\.1\.50$|tools/privacy-check.sh')
[ -n "$r" ] && hit "private IP addresses" "$r"
r=$(echo "$FILES" | xargs grep -nHiE '\b([0-9a-f]{2}:){5}[0-9a-f]{2}\b' 2>/dev/null | grep -v 'tools/privacy-check.sh')
[ -n "$r" ] && hit "MAC addresses" "$r"
r=$(echo "$FILES" | xargs grep -nHoE '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' 2>/dev/null \
    | grep -vE '(noreply|example)\.|@[A-Za-z0-9-]+\.local$' | grep -v 'tools/privacy-check.sh')
[ -n "$r" ] && hit "e-mail addresses" "$r"
if [ -f "$WORDS" ]; then
  while IFS= read -r w; do
    [ -z "$w" ] || [ "${w:0:1}" = "#" ] && continue
    # short words must match as a whole word (a short name must not hit e.g. "Instalando"), longer ones anywhere
    if [ ${#w} -le 5 ]; then o=-nHiwF; else o=-nHiF; fi
    r=$(echo "$FILES" | xargs grep $o -- "$w" 2>/dev/null)
    [ -n "$r" ] && hit "private word \"$w\"" "$r"
  done < "$WORDS"
else
  echo "(no private word list at $WORDS – only generic checks were done)"
fi
[ $bad = 0 ] && echo "✔ no personal data found"
exit $bad
