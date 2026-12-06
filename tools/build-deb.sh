#!/usr/bin/env bash
# Build dist/wayclip_<version>_all.deb: the applet installed system-wide in
# /usr/share/cinnamon/applets, translations in /usr/share/locale.
#
# The maintainer is taken from git config (user.name / user.email) unless
# DEB_MAINTAINER="Name <email>" is set.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UUID="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["uuid"])' "$ROOT/applet/metadata.json")"
VERSION="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$ROOT/applet/metadata.json")"
MAINTAINER="${DEB_MAINTAINER:-$(git -C "$ROOT" config user.name) <$(git -C "$ROOT" config user.email)>}"
PKG=wayclip
OUT="$ROOT/dist"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

for f in "$ROOT"/applet/*.js; do node --check "$f"; done
msgfmt --check -o /dev/null "$ROOT"/applet/po/*.po

# Applet
APPLET_DIR="$STAGE/usr/share/cinnamon/applets/$UUID"
mkdir -p "$APPLET_DIR"
cp -r "$ROOT/applet/." "$APPLET_DIR/"
rm -rf "$APPLET_DIR/__pycache__"

# Translations
for po in "$ROOT"/applet/po/*.po; do
    lang="$(basename "$po" .po)"
    mkdir -p "$STAGE/usr/share/locale/$lang/LC_MESSAGES"
    msgfmt -o "$STAGE/usr/share/locale/$lang/LC_MESSAGES/$UUID.mo" "$po"
done

# Docs
DOC="$STAGE/usr/share/doc/$PKG"
mkdir -p "$DOC"
cp "$ROOT/README.md" "$DOC/"
cat > "$DOC/copyright" <<COPYRIGHT
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: Wayclip
Upstream-Contact: https://woc.is

Files: *
Copyright: 2026 woc.is
License: GPL-3.0-or-later
 On Debian systems, the full text of the GNU General Public License version 3
 can be found in /usr/share/common-licenses/GPL-3.
COPYRIGHT
printf '%s (%s) stable; urgency=low\n\n  * Release %s.\n\n -- %s  %s\n' \
    "$PKG" "$VERSION" "$VERSION" "$MAINTAINER" "$(date -R)" | gzip -9n > "$DOC/changelog.gz"

# Permissions: directories 755, files 644
find "$STAGE" -type d -exec chmod 755 {} +
find "$STAGE" -type f -exec chmod 644 {} +

# Control
mkdir -p "$STAGE/DEBIAN"
SIZE="$(du -sk --exclude=DEBIAN "$STAGE" | cut -f1)"
cat > "$STAGE/DEBIAN/control" <<CONTROL
Package: $PKG
Version: $VERSION
Section: x11
Priority: optional
Architecture: all
Depends: cinnamon (>= 6.8)
Recommends: zbar-tools
Installed-Size: $SIZE
Maintainer: $MAINTAINER
Homepage: https://woc.is
Description: clipboard history applet for Cinnamon on Wayland
 Wayclip keeps a history of the clipboard (Ctrl+C) and of the mouse
 selection (middle click) in a Cinnamon panel applet. It runs inside
 Cinnamon and reacts to clipboard events through Muffin's MetaSelection
 API, so it works on Wayland without polling and without the
 data-control protocol that Muffin does not provide.
 .
 Features: two columns for the two clipboards, drag and drop between
 them, optional merging, images with QR/bar code detection (zbar-tools),
 history saved to disk, password-manager hints respected.
CONTROL
(cd "$STAGE" && find usr -type f -exec md5sum {} + | sort -k2 > DEBIAN/md5sums)
chmod 644 "$STAGE/DEBIAN/control" "$STAGE/DEBIAN/md5sums"

mkdir -p "$OUT"
DEB="$OUT/${PKG}_${VERSION}_all.deb"
dpkg-deb --root-owner-group -Zxz --build "$STAGE" "$DEB" >/dev/null
echo "$DEB"
