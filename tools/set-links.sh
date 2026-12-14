#!/bin/bash
# Set the GitHub and "Buy me a coffee" links everywhere (README, installers, web page, FUNDING.yml).
# Usage:  tools/set-links.sh <github-user-or-org> <buymeacoffee-name>
#   e.g.  tools/set-links.sh someone someone
set -euo pipefail
[ $# -eq 2 ] || { sed -n '2,4p' "$0"; exit 2; }
GH="$1"; BMC="$2"
[[ "$GH" =~ ^[A-Za-z0-9-]+$ && "$BMC" =~ ^[A-Za-z0-9_-]+$ ]] || { echo "invalid name"; exit 2; }
cd "$(dirname "$0")/.."
grep -rlE 'YOUR-GITHUB-USER|YOUR-BMC-NAME' --exclude-dir=.git --exclude=set-links.sh . | while read -r f; do
  sed -i.bak -e "s/YOUR-GITHUB-USER/$GH/g" -e "s/YOUR-BMC-NAME/$BMC/g" "$f" && rm -f "$f.bak"
  echo "updated $f"
done
