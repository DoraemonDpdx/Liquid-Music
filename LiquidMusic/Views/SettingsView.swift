import InnertubeKit
import SwiftUI
import Translation

/// Settings, laid out as in our Seal app: tabs in the header, and frosted cards below.
struct SettingsView: View {
    enum Pane: String, CaseIterable {
        case general = "General", youtube = "YouTube", playback = "Playback", downloads = "Downloads", lyrics = "Lyrics", look = "Look & Feel", credits = "Credits"
    }

    @State private var pane = Pane.general

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                switch pane {
                case .general: GeneralPane()
                case .youtube: YouTubePane()
                case .playback: PlaybackPane()
                case .downloads: DownloadsPane()
                case .lyrics: LyricsPane()
                case .look: LookPane()
                case .credits: CreditsPane()
                }
            }
            .toggleStyle(GlassSwitchStyle())
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
            .padding(20)
        }
        .id(pane)
        .safeAreaBar(edge: .top) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    title
                    Spacer(minLength: 20)
                    tabs
                }
                VStack(alignment: .leading, spacing: 10) {
                    title
                    tabs
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
        }
        .navigationTitle("Settings")
        .toolbar(removing: .title)
    }

    private var title: some View {
        Text("Settings").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
    }

    private var tabs: some View {
        GlassTabs(label: "Settings pages", selection: $pane, options: Pane.allCases.map { ($0, $0.rawValue) }, isGlass: true)
            .fixedSize()
    }
}

// MARK: - Building blocks

private struct SettingsCard<Content: View>: View {
    let title: String
    var footer: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.secondary)
                .padding(.leading, 6)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 14) { content }
                .frame(maxWidth: .infinity, alignment: .leading)
                .frosted()
            if let footer { Text(footer).caption().padding(.horizontal, 6) }
        }
    }
}

/// A name on the left, with a control on the right.
struct SettingRow<Control: View>: View {
    let title: String
    var detail: String?
    @ViewBuilder let control: Control

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let detail { Text(detail).caption() }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            control
        }
    }
}

private extension Text {
    func caption() -> some View {
        font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }
}

private struct GlassButton: View {
    let title: String
    var isProminent = false
    let action: () -> Void

    var body: some View {
        if isProminent {
            Button(title, action: action).buttonStyle(.glassProminent).buttonBorderShape(.capsule)
        } else {
            Button(title, action: action).buttonStyle(.glass).tint(nil).buttonBorderShape(.capsule)
        }
    }
}

// MARK: - Panes

private struct GeneralPane: View {
    @Environment(AppModel.self) private var app
    @AppStorage(AppModel.startPageKey) private var startPage = Section.home.title
    @AppStorage(KeyCommands.key) private var usesSiteKeys = true
    @AppStorage(MenuBarPlayer.key) private var showsMenuBar = true
    @AppStorage(MenuBarPlayer.titleKey) private var showsMenuBarTitle = false
    @AppStorage(LiveActivity.key) private var showsLiveActivity = true

    private var sessionNote: String {
        if let error = SessionStore.shared.saveError { return "Your sign-in couldn’t be saved in the Keychain, so you’ll have to sign in again next time. \(error)" }
        return "Your sign-in is kept in the Mac’s Keychain. The app never sees your password."
    }

    var body: some View {
        SettingsCard(title: "Account", footer: app.account.isSignedIn ? sessionNote : nil) {
            if app.account.isSignedIn {
                HStack(spacing: 14) {
                    ProfilePhoto(profile: app.account.profile, size: 52)
                    SettingRow(title: app.account.name ?? "Signed in", detail: app.account.profile?.handle ?? app.account.profile?.email) {
                        if app.account.profile?.isPremium == true { PremiumBadge() }
                        GlassButton(title: "Sign Out") { Task { await app.account.signOut() } }
                    }
                }
            } else {
                SettingRow(title: "Not signed in", detail: "Sign in to use your library, playlists, and likes.") {
                    GlassButton(title: "Sign In", isProminent: true) { app.showsSignIn = true }
                }
            }
        }
        SettingsCard(title: "Start") {
            SettingRow(title: "Open to", detail: "The page you see when the app starts.") {
                GlassPicker(label: "Open to", selection: $startPage, options: AppModel.startPages.map { ($0.title, $0.title) })
            }
            LinkSettings()
        }
        SettingsCard(title: "Menu Bar") {
            Toggle(isOn: $showsMenuBar) {
                Text("Player in the menu bar")
                Text("Stays there with the window closed.").caption()
            }
            Toggle("Show the song’s name", isOn: $showsMenuBarTitle).disabled(!showsMenuBar)
            Toggle(isOn: $showsLiveActivity) {
                Text("Live Activity")
                Text(LiveActivity.isSupported ? "Shows the song while it plays, in the menu bar or around the notch." : "Needs macOS 27.3 or later.").caption()
            }
            .disabled(!LiveActivity.isSupported)
            .onChange(of: showsLiveActivity) { LiveActivity.shared.settingChanged() }
        }
        UpdatesCard()
        SettingsCard(title: "Keyboard") {
            Toggle(isOn: $usesSiteKeys) {
                Text("YouTube Music’s shortcuts")
                Text("Single keys, as on the website: J for the next song, K for the last one, M to mute.").caption()
            }
            SettingRow(title: "All shortcuts", detail: "Press ? on any page.") {
                GlassButton(title: "Show") { app.infoSheet = .shortcuts }
            }
        }
    }
}

/// The account's own settings, listed as YouTube Music sends them.
private struct YouTubePane: View {
    @Environment(AppModel.self) private var app
    @AppStorage(AppModel.restrictedKey) private var isRestricted = false
    @AppStorage(AppModel.regionKey) private var region = Locale.current.region?.identifier ?? "US"
    @State private var groups: [SettingsGroup]?
    @State private var problem: String?
    @State private var asking: SettingChange?

    var body: some View {
        if !app.account.isSignedIn {
            SettingsCard(title: "Account") {
                SettingRow(title: "Not signed in", detail: "Sign in to see the settings kept in your YouTube account.") {
                    GlassButton(title: "Sign In", isProminent: true) { app.showsSignIn = true }
                }
            }
        }
        if let problem { Label(problem, systemImage: "exclamationmark.triangle.fill").frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 6) }
        Group {
            if let groups {
                ForEach(groups) { group in
                    let items = group.items.filter(isShown)
                    if !items.isEmpty { SettingsCard(title: group.title) { ForEach(items) { row($0) } } }
                }
                Text("These are YouTube Music’s own settings. They also apply on its website and phone app, except Restricted Mode and Location, which this Mac keeps.")
                    .caption().padding(.horizontal, 6)
            } else if problem == nil {
                ProgressView().frame(maxWidth: .infinity).padding(40)
            }
        }
        .task(id: app.account.isSignedIn) { await load() }
        .confirmationDialog(asking?.question?.title ?? "", isPresented: Binding(get: { asking != nil }, set: { if !$0 { asking = nil } }), presenting: asking) { change in
            Button(change.question?.confirm ?? "Continue") { apply(change) }
        } message: { Text($0.question?.message ?? "") }
    }

    /// The website's downloads aren't this app's, and its pages are read in English.
    private func isShown(_ setting: ServiceSetting) -> Bool {
        switch setting.control {
        case .toggle(_, let on, _):
            if let local = on.local { return local.item == "SAFETY_MODE" }
        case .menu(_, let options):
            if let local = options.first?.change.local { return local.item == "I18N_REGION" }
        case .action, .link: break
        }
        // Signed out, the rest would change nothing.
        return app.account.isSignedIn && !setting.id.contains("OFFLINE") && !setting.id.contains("DOWNLOAD")
    }

    @ViewBuilder private func row(_ setting: ServiceSetting) -> some View {
        switch setting.control {
        case .toggle(let isOn, let on, let off):
            Toggle(isOn: Binding(get: { on.local == nil ? isOn : isRestricted }, set: { choose($0 ? on : off) })) {
                Text(setting.title)
                if let detail = setting.detail { Text(detail).caption() }
            }
            .disabled(setting.isLocked)
        case .menu(let selected, let options):
            SettingRow(title: setting.title, detail: setting.detail) {
                GlassPicker(label: setting.title, selection: Binding(
                    get: { options.first?.change.local == nil ? selected ?? "" : region },
                    set: { new in options.first { $0.value == new }.map { choose($0.change) } }
                ), options: options.map { ($0.value, $0.title) })
            }
            .disabled(setting.isLocked)
        case .action(let change):
            SettingRow(title: setting.title, detail: setting.detail) {
                GlassButton(title: change.question?.confirm ?? "Continue") { choose(change) }
            }
        case .link(let url):
            SettingRow(title: setting.title, detail: setting.detail) {
                Link("Open", destination: url).buttonStyle(.glass).tint(nil).buttonBorderShape(.capsule)
            }
        }
    }

    private func choose(_ change: SettingChange) { if change.question == nil { apply(change) } else { asking = change } }

    private func apply(_ change: SettingChange) {
        if let local = change.local {
            if local.item == "SAFETY_MODE" { isRestricted = !local.value.isEmpty } else { region = local.value }
            app.applyPreferences()
            return
        }
        problem = nil
        Task {
            do {
                try await app.client.apply(change)
                await load()
            } catch {
                problem = error.localizedDescription
            }
        }
    }

    private func load() async {
        do {
            groups = try await app.client.settings()
        } catch where !error.isCancellation {
            problem = error.localizedDescription
        } catch {}
    }
}

private struct UpdatesCard: View {
    @Environment(AppModel.self) private var app
    @State private var updater = Updater.shared

    private var status: String {
        switch updater.state {
        case .upToDate: updater.checkedAt == nil ? "Not checked yet." : "Up to date."
        case .checking: "Checking…"
        case .ready(let release): "Version \(release.version) is out."
        case .downloading(let release, _): "Downloading \(release.version)…"
        case .installing: "Installing…"
        case .opened: "The installer is open in Finder."
        case .failed(let reason): reason
        }
    }

    var body: some View {
        SettingsCard(title: "Updates") {
            SettingRow(title: "Liquid Music \(Updater.current)", detail: status) {
                if updater.isBusy {
                    ProgressView().controlSize(.small)
                } else if updater.available == nil {
                    GlassButton(title: "Check for Updates") { updater.open() }
                } else {
                    GlassButton(title: "Update", isProminent: true) { updater.open() }
                }
            }
            if case .downloading(_, let fraction) = updater.state { UpdateProgressBar(fraction: fraction) }
            SettingRow(title: "What’s New", detail: "What this version brings.") {
                GlassButton(title: "Show") { app.showsWhatsNew = true }
            }
            Toggle(isOn: $updater.isAutomatic) {
                Text("Check for updates automatically")
                Text("Asks GitHub once a day.").caption()
            }
        }
    }
}

private struct DownloadsPane: View {
    @Environment(AppModel.self) private var app
    @AppStorage(DownloadFormat.key) private var format = DownloadFormat.m4a
    @AppStorage(DownloadLibrary.playsKey) private var playsDownloads = true

    var body: some View {
        SettingsCard(title: "Files", footer: "Downloads use yt-dlp and ffmpeg from this Mac. They’re made without your Google account.") {
            SettingRow(title: "Format", detail: "AAC keeps YouTube’s sound as it is. MP3 converts it, for older devices.") {
                GlassTabs(label: "Format", selection: $format, options: DownloadFormat.allCases.map { ($0, $0.title) }).fixedSize()
            }
            SettingRow(title: "Folder", detail: "Music > Liquid Music, \(app.downloads.totalSize.formatted(.byteCount(style: .file)))") {
                GlassButton(title: "Show in Finder") { app.downloads.reveal() }
            }
        }
        SettingsCard(title: "Playback") {
            Toggle(isOn: $playsDownloads) {
                Text("Play downloaded copies")
                Text("Works without a connection. These plays don’t reach your YouTube history.").caption()
            }
        }
        SettingsCard(title: "Status") {
            SettingRow(title: app.downloads.problem == nil ? "Ready to download" : "Can’t download yet", detail: app.downloads.problem?.advice) {
                GlassButton(title: "Check Again") { Task { await app.downloads.refresh() } }
            }
        }
        .task { await app.downloads.refresh() }
    }
}

private struct PlaybackPane: View {
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    @AppStorage("nowPlayingVideo") private var showsVideo = false

    var body: some View {
        @Bindable var player = player
        SettingsCard(title: "Sound") {
            SettingRow(title: "Volume") {
                GlassSlider(label: "Volume", value: $player.volume, range: 0...1, step: 0.01) { $0.formatted(.percent.precision(.fractionLength(0))) }
                Text(player.volume, format: .percent.precision(.fractionLength(0))).monospacedDigit().frame(width: 56, alignment: .trailing)
            }
            SettingRow(title: "Speed", detail: "Stays set for every song.") {
                GlassSlider(label: "Speed", value: $player.rate, range: 0.25...2, step: 0.25, describe: PlayerFormat.speed)
                Text(PlayerFormat.speed(player.rate)).monospacedDigit().frame(width: 56, alignment: .trailing)
            }
            // Only some tracks have it.
            if let voiceBoost = player.features.voiceBoost {
                Toggle(isOn: Binding(get: { voiceBoost.isOn }, set: player.setVoiceBoost)) {
                    Text("Voice boost")
                    Text("Makes voices clearer.").caption()
                }
                .disabled(!voiceBoost.isAvailable)
            }
        }
        SettingsCard(title: "Queue") {
            SettingRow(title: "Repeat") {
                GlassTabs(label: "Repeat", selection: Binding(get: { player.queue.repeatMode }, set: { player.setRepeat($0) }), options: [
                    (.off, "Off"), (.all, "Queue"), (.one, "Song"),
                ])
                .fixedSize()
            }
            Toggle(isOn: $player.autoplay) {
                Text("Autoplay similar music")
                Text("Keeps playing when the queue runs out.").caption()
            }
            SettingRow(title: "Sleep timer", detail: "Pauses the music later.") {
                SleepTimerMenu(player: player, title: sleepDescription)
                    .labelStyle(.titleOnly)
                    .menuStyle(.button)
                    .buttonStyle(.glass)
                    .tint(nil)
                    .buttonBorderShape(.capsule)
                    .fixedSize()
            }
        }
        SettingsCard(title: "Video") {
            Toggle(isOn: $showsVideo) {
                Text("Show music videos in Now Playing")
                Text("Plays the picture where the cover would be, when the track is a video.").caption()
            }
            if let captions = player.features.captions {
                Toggle(isOn: Binding(get: { captions.isOn }, set: player.setCaptions)) {
                    Text("Captions")
                    Text("This track has them.").caption()
                }
            }
        }
        SettingsCard(title: "Details") {
            SettingRow(title: "Stats for nerds", detail: "How the current song is streaming.") {
                GlassButton(title: "Show") { app.infoSheet = .stats }.disabled(player.current == nil)
            }
        }
    }

    private var sleepDescription: String {
        switch player.sleepTimer {
        case .off: "Off"
        case .endOfTrack: "End of Song"
        case .at(let date): "At \(date.formatted(date: .omitted, time: .shortened))"
        }
    }
}

private struct LyricsPane: View {
    @Environment(AppModel.self) private var app
    @AppStorage("nowPlayingLyrics") private var showsLyrics = true
    @AppStorage(LyricsSettings.betterLyrics) private var usesBetterLyrics = true
    @AppStorage(LyricsSettings.unison) private var usesUnison = true
    @AppStorage(LyricsSettings.wordByWord) private var isWordByWord = true
    @AppStorage(LyricsSettings.size) private var size = LyricsSettings.Size.medium
    @AppStorage(LyricsSettings.offset) private var offset = 0.0
    @AppStorage(LyricsSettings.romanizes) private var romanizes = false
    @AppStorage(LyricsSettings.translation) private var translation = ""
    @State private var languages: [Locale.Language] = []

    private var translationOptions: [(value: String, title: String)] {
        // The chosen language is named before the list has loaded.
        let shown = languages.isEmpty && !translation.isEmpty ? [Locale.Language(identifier: translation)] : languages
        return shown.map { ($0.minimalIdentifier, LyricsSettings.name(of: $0)) }
    }

    var body: some View {
        SettingsCard(title: "Display") {
            Toggle("Show lyrics in Now Playing", isOn: $showsLyrics)
            Toggle(isOn: $isWordByWord) {
                Text("Highlight word by word")
                Text("When the lyrics have timing for each word.").caption()
            }
            SettingRow(title: "Text size") {
                GlassTabs(label: "Text size", selection: $size, options: LyricsSettings.Size.allCases.map { ($0, $0.label) }).fixedSize()
            }
            SettingRow(title: "Theme", detail: app.themes.active?.theme.title ?? "Default") {
                GlassButton(title: "Browse Themes") { app.section = .themes }
            }
        }
        SettingsCard(title: "Timing") {
            SettingRow(title: LyricsSettings.describe(offset: offset), detail: "Adjust this if lyrics run ahead or behind, such as with wireless headphones.") {
                GlassSlider(label: "Timing", value: $offset, range: -3...3, step: 0.1) { LyricsSettings.describe(offset: $0) }
            }
        }
        SettingsCard(title: "Languages") {
            Toggle(isOn: $romanizes) {
                Text("Show romanization")
                Text("Spells lyrics in other scripts, such as Hindi or Japanese, in Latin letters.").caption()
            }
            SettingRow(title: "Translate to", detail: "Translated on this Mac. macOS may ask to download a language first.") {
                GlassPicker(
                    label: "Translate to",
                    selection: $translation,
                    options: [("", "Off")] + translationOptions
                )
            }
        }
        .task {
            languages = await LyricsSettings.translationLanguages()
                .sorted { LyricsSettings.name(of: $0).localizedCompare(LyricsSettings.name(of: $1)) == .orderedAscending }
        }
        SettingsCard(
            title: "Sources",
            footer: "Asked in this order, then YouTube Music. A source that’s on receives the video ID of each song whose lyrics you open. Better Lyrics also gets its title, artist, album, and length. Neither gets your account."
        ) {
            Toggle(isOn: $usesBetterLyrics) {
                Text("Better Lyrics")
                Text("Word-timed lyrics for many popular songs.").caption()
            }
            Toggle(isOn: $usesUnison) {
                Text("Unison")
                Text("Lyrics submitted and rated by the Better Lyrics community.").caption()
            }
        }
    }
}

private struct LookPane: View {
    @AppStorage(Interface.key) private var interface = Interface.glass
    @AppStorage(Appearance.key) private var appearance = Appearance.system
    @AppStorage(WindowTint.key) private var tint = WindowTint.artwork

    var body: some View {
        SettingsCard(title: "Layout", footer: "The YouTube Music layout isn’t advised yet: it’s unfinished, and always dark. Liquid Glass is the default.") {
            GlassTabs(label: "Layout", selection: $interface, options: Interface.allCases.map { ($0, $0 == .site ? "\($0.title) (Not Advised)" : $0.title) })
        }
        SettingsCard(title: "Appearance") {
            GlassTabs(label: "Appearance", selection: $appearance, options: Appearance.allCases.map { ($0, $0.title) })
                .onChange(of: appearance) { Appearance.applyStored() }
                .disabled(interface == .site)
        }
        SettingsCard(title: "Window Tint", footer: "Artwork takes its colour from the song that’s playing.") {
            GlassTabs(label: "Window tint", selection: $tint, options: WindowTint.allCases.map { ($0, $0.title) })
        }
        SettingsCard(title: "Accent Color") { AccentPicker() }
    }
}

private struct CreditsPane: View {
    @State private var showsLicenses = false

    var body: some View {
        VStack(spacing: 4) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 144, height: 144).accessibilityHidden(true)
            Text("Liquid Music").font(.largeTitle.bold())
            if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String { Text("Version \(version)").caption() }
            Text("Made by Dpdx Studios").caption()
            Link("dpdx.in", destination: URL(string: "https://dpdx.in")!)
                .buttonStyle(.glass)
                .tint(nil)
                .buttonBorderShape(.capsule)
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        SettingsCard(title: "Music") {
            credit("YouTube Music", by: "Google", "All music, search, and playback. Songs play in its own web player, and the player menu, search, and shortcuts follow its design.", url: "https://music.youtube.com", link: "Visit Site")
        }
        SettingsCard(title: "Lyrics") {
            credit("Braccato and RICS", by: "Boidushya Bhattacharya and Better Lyrics", "Their code is in this app. It compiles and draws themed lyrics. MIT license.", url: "https://github.com/better-lyrics/braccato")
            credit("Better Lyrics Themes", by: "the theme authors", "The marketplace and every theme in it. Each theme names its author.", url: "https://github.com/better-lyrics/themes")
            credit("Better Lyrics", by: "Boidushya and contributors", "Word-timed lyrics come from its service, and the lyrics features copy its ideas.", url: "https://github.com/better-lyrics/better-lyrics")
            credit("Better Lyrics Safari", by: "Tzu-Hsien Chao", "The lyrics features and settings are modeled on this Safari port.", url: "https://github.com/danny900714/better-lyrics-safari")
            credit("Unison", by: "Better Lyrics and its community", "Lyrics submitted and rated by listeners.", url: "https://unison.betterlyrics.org", link: "Visit Site")
        }
        SettingsCard(title: "Downloads") {
            credit("yt-dlp", by: "the yt-dlp contributors", "Fetches the songs you download. It isn’t part of this app; your own copy is used.", url: "https://github.com/yt-dlp/yt-dlp")
        }
        SettingsCard(title: "More from Dpdx Studios") {
            SettingRow(title: "Seal for Mac", detail: "A Liquid Glass video and audio downloader.") {
                Link("GitHub", destination: URL(string: "https://github.com/DoraemonDpdx/Seal-MacOS")!)
                    .buttonStyle(.glass)
                    .tint(nil)
                    .buttonBorderShape(.capsule)
            }
        }
        SettingsCard(title: "Legal", footer: "Liquid Music is unofficial and not affiliated with YouTube, Google, or Better Lyrics.") {
            SettingRow(title: "Open-source licenses") { GlassButton(title: "Show") { showsLicenses = true } }
        }
        .sheet(isPresented: $showsLicenses) { LicensesView() }
    }

    private func credit(_ project: String, by owner: String, _ use: String, url: String, link: String = "GitHub") -> some View {
        SettingRow(title: project, detail: "By \(owner). \(use)") {
            Link(link, destination: URL(string: url)!)
                .buttonStyle(.glass)
                .tint(nil)
                .buttonBorderShape(.capsule)
        }
    }
}

private struct LicensesView: View {
    @Environment(\.dismiss) private var dismiss
    private let text = Bundle.main.url(forResource: "Licenses", withExtension: "txt")
        .flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                Text(text)
                    .font(.callout)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
            }
            Divider()
            HStack {
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
            .padding(16)
        }
        .frame(width: 560, height: 520)
    }
}
