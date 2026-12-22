#!/bin/sh
# Builds Liquid Music into ./build and opens it. Pass "release" for an optimised build.
set -e
cd "$(dirname "$0")"
case "$1" in release) configuration=Release ;; *) configuration=Debug ;; esac
xcodebuild -project LiquidMusic.xcodeproj -scheme LiquidMusic -configuration "$configuration" \
  -derivedDataPath build -destination 'platform=macOS' -quiet build
app="build/Build/Products/$configuration/Liquid Music.app"

# The Keychain recognises an app by its signature. With an Apple certificate that stays the same from
# build to build. Without one, macOS asks for permission after every rebuild. LIQUID_SIGN=- skips this.
identity=${LIQUID_SIGN:-$(security find-identity -v -p codesigning | awk '/Apple Development|Developer ID Application/ {print $2; exit}')}
if [ -n "$identity" ] && [ "$identity" != - ]; then
  for library in "$app"/Contents/MacOS/*.dylib "$app"/Contents/PlugIns/*.appex/Contents/MacOS/*.dylib; do
    if [ -e "$library" ]; then codesign --force --sign "$identity" "$library"; fi
  done
  # The extension first, since the app's signature covers it.
  codesign --force --sign "$identity" --options runtime --preserve-metadata=entitlements "$app"/Contents/PlugIns/*.appex
  codesign --force --sign "$identity" --options runtime --preserve-metadata=entitlements "$app"
fi

# The sandbox lets the app run these two scripts, and only the user can put them there.
scripts="$HOME/Library/Application Scripts/app.liquidmusic.LiquidMusic"
mkdir -p "$scripts"
install -m 755 LiquidMusic/Helper/download.sh LiquidMusic/Helper/update.sh "$scripts/"

if [ "$2" != --no-open ]; then open "$app"; fi
