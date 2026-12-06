#!/usr/bin/env bash
# Deploy the applet into the running Cinnamon session.
#
#   ./install.sh            copy applet/ into ~/.local and reload it (if it is on a panel)
#   ./install.sh --check    only report whether the deployed copy is current
#   ./install.sh --remove   remove the deployed copy
set -euo pipefail

UUID="wayclip@woc.is"
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="$HOME/.local/share/cinnamon/applets/$UUID"

cinnamon_eval() {
    dbus-send --session --print-reply --dest=org.Cinnamon /org/Cinnamon org.Cinnamon.Eval \
        string:"$1" | tail -1
}

is_loaded() {
    cinnamon_eval "(function(){return imports.ui.appletManager.definitions.some(d=>d.uuid==\"$UUID\")?\"yes\":\"no\";})()" \
        | grep -q yes
}

# GJS caches the xlet's importer with the directory it was first loaded from.
# When the applet moves between /usr/share (the .deb) and ~/.local (this
# script), point that importer at the directory Cinnamon will load now.
reload_applet() {
    local dir="${1:-$TARGET}"
    cinnamon_eval "(function(){let o=imports.searchPath.slice();try{imports.searchPath=[\"$(dirname "$dir")\"];imports[\"$UUID\"].searchPath=[\"$dir\"];}catch(e){}finally{imports.searchPath=o;}let E=imports.ui.extension; E.reloadExtension(\"$UUID\", E.Type.APPLET); return \"ok\";})()" >/dev/null
}

case "${1:-}" in
--check)
    if diff -rq -x __pycache__ "$REPO/applet" "$TARGET" >/dev/null 2>&1; then
        echo "up to date"
    else
        echo "deployed copy differs from repo"
        exit 1
    fi
    ;;
--remove)
    rm -rf "$TARGET"
    rm -f "$HOME"/.local/share/locale/*/LC_MESSAGES/"$UUID".mo
    if [ -d "/usr/share/cinnamon/applets/$UUID" ] && is_loaded; then
        reload_applet "/usr/share/cinnamon/applets/$UUID"
        echo "removed $TARGET; the system copy (.deb) is loaded now"
    else
        echo "removed $TARGET (remove the applet from the panel too, if it is still there)"
    fi
    ;;
"")
    for f in "$REPO"/applet/*.js; do node --check "$f"; done
    mkdir -p "$TARGET"
    cp -r "$REPO/applet/." "$TARGET/"
    rm -rf "$TARGET/__pycache__"
    # Translations, where Cinnamon looks for a user-installed xlet.
    for po in "$REPO"/applet/po/*.po; do
        [ -e "$po" ] || continue
        lang="$(basename "$po" .po)"
        mkdir -p "$HOME/.local/share/locale/$lang/LC_MESSAGES"
        msgfmt -o "$HOME/.local/share/locale/$lang/LC_MESSAGES/$UUID.mo" "$po"
    done
    if is_loaded; then
        reload_applet
        echo "deployed and reloaded"
    else
        echo "deployed; add 'Wayclip' to a panel via Applets (cinnamon-settings applets)"
    fi
    ;;
*)
    echo "usage: $0 [--check|--remove]" >&2
    exit 2
    ;;
esac
