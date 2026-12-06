#!/usr/bin/env bash
# Build the tree for the cinnamon-spices-applets repository in
# dist/spices/<uuid>/: info.json, README.md, screenshot.png and files/<uuid>/.
# Copy that directory into a fork of linuxmint/cinnamon-spices-applets and
# open a pull request.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UUID="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["uuid"])' "$ROOT/applet/metadata.json")"
OUT="$ROOT/dist/spices/$UUID"

for f in "$ROOT"/applet/*.js; do node --check "$f"; done
msgfmt --check -o /dev/null "$ROOT"/applet/po/*.po

rm -rf "$OUT"
mkdir -p "$OUT/files/$UUID"
cp -r "$ROOT/applet/." "$OUT/files/$UUID/"
rm -rf "$OUT/files/$UUID/__pycache__"
cp "$ROOT/packaging/spices/info.json" "$ROOT/packaging/spices/README.md" "$OUT/"
cp "$ROOT/docs/screenshots/window.png" "$OUT/screenshot.png"
echo "$OUT"
