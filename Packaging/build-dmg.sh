#!/bin/bash
# Usage: Packaging/build-dmg.sh <Liquid Music.app> <version> <output.dmg>
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
app="$1" version="$2" output="$3" name="Liquid Music"
stage="$(mktemp -d)" mount=""
cleanup() {
    if [[ -n "$mount" ]] && ! hdiutil detach "$mount" >/dev/null; then
        echo "Eject $mount, then remove $stage." >&2
        return
    fi
    rm -rf "$stage"
}
trap cleanup EXIT
# dmgbuild needs Python 3.10 or newer; the python3 that comes with macOS is older.
python=""
for candidate in python3 python3.14 python3.13 python3.12 /opt/homebrew/bin/python3 /usr/local/bin/python3; do
    if command -v "$candidate" >/dev/null && "$candidate" -c 'import sys; sys.exit(sys.version_info < (3, 10))' 2>/dev/null; then python="$candidate"; break; fi
done
[[ -n "$python" ]] || { echo 'Packaging needs Python 3.10 or newer: brew install python' >&2; exit 1; }
"$python" -m venv "$stage/venv"
"$stage/venv/bin/python" -m pip --disable-pip-version-check -q install 'dmgbuild==1.6.7'
# One picture for each display scale. dmgbuild joins them.
for scale in 1 2; do
    swift "$here/background.swift" "$stage/$scale.png" "$scale" "$version"
done
sips -s format tiff "$stage/1.png" --out "$stage/background.tiff" >/dev/null
sips -s format tiff "$stage/2.png" --out "$stage/background@2x.tiff" >/dev/null
# Attached where Finder will attach it, so the window's picture is found by the path users see.
attach() {
    hdiutil attach "$@" -nobrowse -noautoopen -plist > "$stage/attach.plist"
    mount="$("$python" -c 'import plistlib,sys; print(next(e["mount-point"] for e in plistlib.load(open(sys.argv[1],"rb"))["system-entities"] if "mount-point" in e))' "$stage/attach.plist")"
    [[ "$mount" == "/Volumes/$name" ]] || { echo "It mounted at $mount. Eject any other $name disk and build again." >&2; exit 1; }
}
detach() { hdiutil detach "$mount" >/dev/null; mount=""; }
"$stage/venv/bin/dmgbuild" -s "$here/installer.py" -D "app=$app" -D "background=$stage/background.tiff" -D format=UDRW "$name" "$stage/rw.dmg" >/dev/null
attach -readwrite "$stage/rw.dmg"
"$stage/venv/bin/python" "$here/finish_dmg.py" patch "$mount" "$name"
sync
detach
hdiutil convert "$stage/rw.dmg" -format UDZO -imagekey zlib-level=9 -o "$stage/final.dmg" >/dev/null
hdiutil verify -quiet "$stage/final.dmg"
attach -readonly "$stage/final.dmg"
"$stage/venv/bin/python" "$here/finish_dmg.py" verify "$mount" "$name"
"$stage/venv/bin/python" "$here/finish_dmg.py" alias "$mount" "$name" > "$stage/alias.bin"
resolved="$(swift "$here/resolve_alias.swift" "$stage/alias.bin")"
[[ "$resolved" == "/Volumes/$name/.background/background.tiff" ]] || { echo "Finder would look for the picture at $resolved" >&2; exit 1; }
[[ "$(readlink "$mount/Applications")" == /Applications ]]
codesign --verify --deep --strict "$mount/$name.app"
detach
mkdir -p "$(dirname "$output")"
mv -f "$stage/final.dmg" "$output"
echo "Built $output"
