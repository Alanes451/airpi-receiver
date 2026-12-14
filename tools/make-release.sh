#!/bin/bash
# Build dist/AirPi-Receiver-<version>.zip (for GitHub Releases) from the committed files
# (before the first commit: from the staged files).
# The ZIP keeps the executable bits, so Install-AirPi.command works after unpacking on a Mac.
set -euo pipefail
cd "$(dirname "$0")/.."
V=$(cat VERSION); mkdir -p dist
REF=HEAD; git rev-parse -q --verify HEAD >/dev/null || REF=$(git write-tree)
git archive --format=zip --prefix="AirPi-Receiver-$V/" -o "dist/AirPi-Receiver-$V.zip" "$REF"
echo "dist/AirPi-Receiver-$V.zip"
