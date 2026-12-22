#!/bin/sh
# Liquid Music's update helper. A sandboxed app can't replace itself, so macOS runs this for it.
#
#   update.sh <version> <path to Liquid Music.app> <its process id>
#
# It installs only that release, only from the repository below, and only if the download matches the
# checksum GitHub gives. The old copy stays in place if anything fails.
PATH=/usr/bin:/bin:/usr/sbin:/sbin
export PATH
api=https://api.github.com/repos/DoraemonDpdx/Liquid-Music/releases/latest
downloads=https://github.com/DoraemonDpdx/Liquid-Music/releases/download/
bundle=app.liquidmusic.LiquidMusic

version=$1 app=$2 pid=$3
fail() { echo "ERROR: $1" >&2; exit 1; }
info() { plutil -extract "$2" raw "$1/Contents/Info.plist" 2>/dev/null; }
team() { codesign -dv "$1" 2>&1 | sed -n 's/^TeamIdentifier=//p'; }

case "$version" in *[!0-9.]*|'') fail "That isn't a version number." ;; esac
case "$pid" in *[!0-9]*|'') fail "That isn't a process." ;; esac
case "$app" in /*.app) ;; *) fail "That isn't an app." ;; esac
[ "$(info "$app" CFBundleIdentifier)" = $bundle ] || fail "That isn't Liquid Music."
parent=$(dirname "$app")
[ -w "$parent" ] || fail "Liquid Music can't change the folder it's in. Move it to Applications and try again."

work=$(mktemp -d "$parent/.liquid-music-update.XXXXXX") || fail "There's no room to prepare the update."
trap 'rm -rf "$work"' EXIT

curl -fsSL --max-time 30 -o "$work/release.json" "$api" || fail "GitHub didn't answer. Try again later."
field() { plutil -extract "$1" raw "$work/release.json" 2>/dev/null; }
[ "$(field tag_name)" = "v$version" ] || fail "A different version is out now. Check again."
number=0 url= digest=
while name=$(field "assets.$number.name"); do
  case "$name" in *.zip) url=$(field "assets.$number.browser_download_url"); digest=$(field "assets.$number.digest"); break ;; esac
  number=$((number + 1))
done
case "$url" in "$downloads"*) ;; *) fail "This release has nothing to install." ;; esac
case "$digest" in sha256:*) ;; *) fail "This release has no checksum, so it can't be checked." ;; esac

size=$(field "assets.$number.size")
curl -fsSL -o "$work/update.zip" "$url" &
curl=$!
while kill -0 $curl 2>/dev/null; do
  have=$(stat -f %z "$work/update.zip" 2>/dev/null || echo 0)
  case "$size" in ''|0|*[!0-9]*) ;; *) echo "PROGRESS $((have * 100 / size))" ;; esac
  sleep 0.2
done
wait $curl || fail "The update couldn't be downloaded."
echo INSTALLING
[ "sha256:$(shasum -a 256 "$work/update.zip" | cut -d' ' -f1)" = "$digest" ] || fail "The download didn't match its checksum, so it was thrown away."
mkdir "$work/new"
ditto -x -k "$work/update.zip" "$work/new" || fail "The update couldn't be opened."
new="$work/new/Liquid Music.app"
[ "$(info "$new" CFBundleIdentifier)" = $bundle ] && [ "$(info "$new" CFBundleShortVersionString)" = "$version" ] \
  || fail "The download isn't the version it says it is."
codesign --verify --deep --strict "$new" 2>/dev/null || fail "The update is damaged."

# On the developer's own Mac, keep the certificate the Keychain already knows. Elsewhere this does nothing.
if [ "$(team "$app")" != "$(team "$new")" ]; then
  identity=$(security find-identity -v -p codesigning | awk '/Apple Development|Developer ID Application/ {print $2; exit}')
  if [ -n "$identity" ]; then
    for part in "$new"/Contents/PlugIns/*.appex "$new"; do
      [ -e "$part" ] || continue
      codesign --force --sign "$identity" --options runtime --preserve-metadata=entitlements "$part" 2>/dev/null || fail "The update couldn't be signed."
    done
  fi
fi

mv "$app" "$work/old" || fail "The old version couldn't be moved."
if ! mv "$new" "$app"; then
  mv "$work/old" "$app"
  fail "The update couldn't be put in place."
fi
# The new version brings its own helpers.
for name in download.sh update.sh; do
  if [ -f "$app/Contents/Resources/$name" ]; then
    install -m 755 "$app/Contents/Resources/$name" "$(dirname "$0")/.$name.new" && mv "$(dirname "$0")/.$name.new" "$(dirname "$0")/$name"
  fi
done

# Opens the new copy once the old one has quit.
nohup /bin/sh -c 'n=0; while kill -0 "$1" 2>/dev/null && [ $n -lt 150 ]; do sleep 0.2; n=$((n + 1)); done; open "$2"' sh "$pid" "$app" >/dev/null 2>&1 </dev/null &
echo DONE
