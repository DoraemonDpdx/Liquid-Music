<p align="center"><img src="docs/images/icon.png" width="128" alt="Liquid Music icon"></p>
<h1 align="center">Liquid Music</h1>
<p align="center">YouTube Music as a native Mac app, in Liquid Glass.</p>
<p align="center"><a href="https://github.com/DoraemonDpdx/Liquid-Music/releases/latest"><b>Download for macOS 26 or later</b></a></p>

![An artist page, with a song playing and the queue open](docs/images/album.png)

## What it does

| | |
|---|---|
| **Your music** | Home, Explore, charts, moods, podcasts, search, and your library after you sign in |
| **Playlists** | Make, edit, and reorder them, and invite people to add songs |
| **Lyrics** | Synced word by word where available, with themes, romanization, and translation |
| **Menu bar** | A small player that stays when the window is closed, and a Live Activity on macOS 27.3 |
| **Links** | Can open music.youtube.com links from other apps |
| **Updates** | Finds new versions on GitHub and shows what changed |

Ads and Premium work as they do on the website.

## A look around

| What's New | Updates |
|---|---|
| ![What's New](docs/images/whats-new.png) | ![An example update](docs/images/update.png) |

![Credits](docs/images/credits.png)

## Install

1. Download the `.dmg` from [Releases](https://github.com/DoraemonDpdx/Liquid-Music/releases/latest) and open it.
2. Drag Liquid Music to Applications.
3. The app isn't notarized by Apple, so macOS blocks it the first time. Open it once, then go to System Settings > Privacy & Security and choose **Open Anyway**.

Downloading songs needs a helper that only a build from source installs, along with `yt-dlp` and `ffmpeg`. Everything else works from the `.dmg`.

> [!WARNING]
> **The YouTube Music layout isn't advised at the moment.** Settings > Look & Feel can lay the app out like the website, but that layout is unfinished. Stay on Liquid Glass, the default.

## Build it yourself

Needs Xcode 27.

    ./build.sh            # build and open
    ./build.sh release    # optimised build

Or open `LiquidMusic.xcodeproj`. The one third-party part is the lyrics renderer described under Themes; its built copy is checked in, so nothing needs installing.

## How it works

- **`Packages/InnertubeKit`** talks to Innertube, YouTube Music's private web API, and turns its JSON into plain models. It also holds the play queue. No UI.
- **`LiquidMusic/Playback`** plays audio through YouTube Music's own web player in a hidden window. `PlayerBridge.js` reports its state and keeps it on the app's queue. Ads and Premium work as they do on the website. `FilePlayer.swift` plays downloaded songs from the disk instead. When YouTube lets an ad be skipped, its own Skip button is shown in the app's window, because it only accepts real clicks. Now Playing can show YouTube's own picture the same way, for tracks that are videos.
- **`LiquidMusic/Account`** signs in on Google's page in a web view. `SessionStore.swift` keeps the session (Google's cookies, never a password) in the Keychain, and only in memory while the app runs. The app's own requests send it only to music.youtube.com.
- **`LiquidMusic/Downloads`** saves songs into Music > Liquid Music with your own copy of yt-dlp and ffmpeg (`brew install yt-dlp ffmpeg`), without your account. The app is sandboxed, so macOS runs `Helper/download.sh` for it from `~/Library/Application Scripts`, where `build.sh` puts it. YouTube's terms restrict downloading; save only what you have the right to keep.
- **`LiquidMusic/Views`** is the interface. `GlassControls.swift` has the switches, sliders, tabs, and cards, and `WindowBackdrop.swift` the tinted blur behind the window.
- **`LiquidMusic/KeyCommands.swift`** has the website's single-key shortcuts. Press ? in the app for the list.

`build.sh` signs with your Apple Development certificate if there is one, so the Keychain recognises each new build.

## Lyrics

Songs are looked up in [Better Lyrics](https://better-lyrics.boidu.dev/), then [Unison](https://unison.betterlyrics.org), then YouTube Music. Settings can turn the first two off. A source that is on receives the video ID of each song whose lyrics you open, and Better Lyrics also gets its title, artist, album, and length.

Better Lyrics answers without a key only for songs it already has; the rest fall through to the next source. Unison is free for personal, non-profit, and open-source use, so check its terms before selling this app.

Romanization and translation run on the Mac, with Foundation and Apple's Translation framework.

## Themes

Lyrics Themes lists the public [Better Lyrics marketplace](https://github.com/better-lyrics/themes). Themes are downloaded when installed, never bundled, and run as stylesheets only: the page they're used in runs no script but the app's. A theme can load fonts and pictures from the web.

`LiquidMusic/Lyrics/LyricsStage.js` is built from `Tools/lyrics-stage`:

    cd Tools/lyrics-stage && npm install && npm run build

It contains [Braccato](https://github.com/better-lyrics/braccato), the renderer Better Lyrics itself uses, so themes look as they were written. Rules for the YouTube Music website's layout, and shader backgrounds, have no effect here.

## Tests

    cd Packages/InnertubeKit
    swift test            # saved responses
    LIVE=1 swift test     # also calls the real service

Innertube is undocumented and changes without notice. When a page comes up empty, run the live tests first, then look in `Parser.swift`.

## Credits

- [Braccato](https://github.com/better-lyrics/braccato) and [RICS](https://github.com/better-lyrics/rics), by Boidushya Bhattacharya and Better Lyrics. MIT. **Their code is included**, in `LyricsStage.js`; the licenses are in `LiquidMusic/Licenses.txt`.
- [Better Lyrics themes](https://github.com/better-lyrics/themes), each by its own author. Downloaded on request.
- [Better Lyrics](https://github.com/better-lyrics/better-lyrics) by Boidushya and contributors, and [Better Lyrics Safari](https://github.com/danny900714/better-lyrics-safari) by [Tzu-Hsien Chao](https://github.com/danny900714). Both GPL-3.0. The lyrics features are modelled on theirs and rewritten in Swift, with no code taken from these two.
- [Unison](https://unison.betterlyrics.org), lyrics by its community.
- YouTube Music, by Google, for the music, playback, and the design that search, the player menu, and the shortcuts follow.

This is an unofficial app, not affiliated with YouTube or Google.

Made by [Dpdx Studios](https://dpdx.in), who also make [Seal for Mac](https://github.com/DoraemonDpdx/Seal-MacOS).

## Releases and updates

The app asks GitHub once a day for a newer release of `DoraemonDpdx/Liquid-Music`. `Helper/update.sh` installs it after checking its checksum, bundle and signature. It needs a public repository, a tag like `v0.2.0`, and one `.zip` holding `Liquid Music.app`.

    ./release.sh 0.2.0              # builds the .dmg to install from and the .zip for updates, in dist/
    ./release.sh 0.2.0 --publish    # also puts it on GitHub, with the notes in Packaging/notes/0.2.0.md

Release builds are signed ad hoc, so they carry no personal certificate. Copies without the helper, which `build.sh` installs, download the new `.dmg`, check it, and open it for you to install from.

## License

[Apache 2.0](LICENSE). Use it, change it, and share it for free, but keep the credit: copies and anything built from this must carry the [NOTICE](NOTICE), which names Dpdx Studios. The code included from Braccato and RICS stays under its own MIT license.
