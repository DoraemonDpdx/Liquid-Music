#!/bin/sh
# Builds dist/Liquid-Music-<version>.dmg to install from and a .zip for the updater. With --publish it also makes the GitHub release.
set -e
cd "$(dirname "$0")"
version=$1
case "$version" in *[!0-9.]*|'') echo "Usage: ./release.sh 0.2.0 [--publish]" >&2; exit 2 ;; esac
if [ "$2" = --publish ] && [ ! -f "Packaging/notes/$version.md" ]; then echo "Write Packaging/notes/$version.md first." >&2; exit 2; fi
xcodebuild -project LiquidMusic.xcodeproj -scheme LiquidMusic -configuration Release -derivedDataPath build/release \
  -destination 'generic/platform=macOS' -quiet MARKETING_VERSION="$version" build
app="build/release/Build/Products/Release/Liquid Music.app"
# Debug symbols hold the folders it was built in, and with them the builder's user name.
strip -S -x "$app/Contents/MacOS/Liquid Music" "$app"/Contents/PlugIns/*.appex/Contents/MacOS/*
if grep -rqaF "$HOME/" "$app"; then echo "The app still holds paths from this Mac." >&2; exit 1; fi
# Ad hoc: a personal certificate would carry its owner's name.
codesign --force --sign - --preserve-metadata=entitlements "$app"/Contents/PlugIns/*.appex
codesign --force --sign - --preserve-metadata=entitlements "$app"
codesign --verify --deep --strict "$app"
mkdir -p dist
zip="dist/Liquid-Music-$version.zip"
rm -f "$zip"
ditto -c -k --keepParent "$app" "$zip"
echo "Built $zip"
dmg="dist/Liquid-Music-$version.dmg"
Packaging/build-dmg.sh "$app" "$version" "$dmg"
if [ "$2" = --publish ]; then
  gh release create "v$version" "$dmg" "$zip" --repo DoraemonDpdx/Liquid-Music --title "Liquid Music $version" --notes-file "Packaging/notes/$version.md"
fi
