#!/bin/sh
# Liquid Music's download helper. The app is sandboxed and can't start other programs, so macOS runs
# this for it from ~/Library/Application Scripts/app.liquidmusic.LiquidMusic, where build.sh puts it.
#
#   download.sh check                  says whether yt-dlp and ffmpeg are installed
#   download.sh <video id> <m4a|mp3>   saves one song into ~/Music/Liquid Music
#
# It uses no account and no cookies. Closing its input cancels the download.
PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin
export PATH

if [ "$1" = check ]; then
  for tool in yt-dlp ffmpeg; do command -v $tool >/dev/null || echo "missing $tool"; done
  exit 0
fi

# Nothing but a plain identifier and a known format gets any further.
case "$1" in *[!A-Za-z0-9_-]*|'') echo "ERROR: Not a video identifier." >&2; exit 2 ;; esac
[ ${#1} -eq 11 ] || { echo "ERROR: Not a video identifier." >&2; exit 2; }
case "$2" in m4a|mp3) ;; *) echo "ERROR: Unknown format." >&2; exit 2 ;; esac

# HOME can point into the app's container here.
home=$(/usr/bin/id -P | /usr/bin/cut -d: -f9)
folder="$home/Music/Liquid Music"
mkdir -p "$folder" || exit 1

exec 3<&0
yt-dlp --ignore-config --no-playlist --no-mtime --quiet --no-warnings --progress --newline \
  --progress-template 'download:PROGRESS %(progress._percent_str)s' \
  --print 'after_move:FILE %(filepath)s' \
  --format 'bestaudio[ext=m4a]/bestaudio' --extract-audio --audio-format "$2" --audio-quality 0 \
  --embed-metadata --embed-thumbnail --convert-thumbnails jpg \
  --ppa "ThumbnailsConvertor+ffmpeg_o:-c:v mjpeg -vf crop='min(iw\,ih)':'min(iw\,ih)'" \
  --paths "$folder" --paths temp:.partial --output '%(title).150B [%(id)s].%(ext)s' \
  -- "https://music.youtube.com/watch?v=$1" </dev/null 3<&- &
child=$!
(read -r _ <&3; kill "$child") >/dev/null 2>&1 &
watcher=$!
exec 3<&-
wait "$child"
status=$?
kill "$watcher" 2>/dev/null
exit $status
