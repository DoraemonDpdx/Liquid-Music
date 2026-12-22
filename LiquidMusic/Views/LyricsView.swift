import InnertubeKit
import NaturalLanguage
import OSLog
import SwiftUI
@preconcurrency import Translation

/// Keys and values shared by the settings page and the lyrics themselves.
enum LyricsSettings {
    static let betterLyrics = "lyricsFromBetterLyrics"
    static let unison = "lyricsFromUnison"
    static let wordByWord = "lyricsWordByWord"
    static let size = "lyricsSize"
    static let offset = "lyricsOffset"
    static let romanizes = "lyricsRomanization"
    /// A language identifier, or empty for none.
    static let translation = "lyricsTranslation"

    @concurrent static func translationLanguages() async -> [Locale.Language] {
        await LanguageAvailability().supportedLanguages
    }

    @concurrent static func canTranslate(from source: Locale.Language, to target: Locale.Language) async -> Bool {
        await LanguageAvailability().status(from: source, to: target) != .unsupported
    }

    static func name(of language: Locale.Language) -> String {
        Locale.current.localizedString(forIdentifier: language.minimalIdentifier) ?? language.minimalIdentifier
    }

    enum Size: String, CaseIterable {
        case small, medium, large

        var label: String { rawValue.capitalized }
        var scale: CGFloat {
            switch self {
            case .small: 0.82
            case .medium: 1
            case .large: 1.25
            }
        }
    }

    static func describe(offset: Double) -> String {
        let tenths = (offset * 10).rounded() / 10
        if tenths == 0 { return "As timed" }
        return "\(abs(tenths).formatted(.number.precision(.fractionLength(1)))) s \(tenths > 0 ? "earlier" : "later")"
    }
}

struct LyricsView: View {
    enum Style { case panel, fullScreen }
    private enum Phase { case loading, loaded(Lyrics), missing, failed(String) }
    private struct Request: Equatable { let videoID: String?; let services: [LyricsService] }

    let style: Style
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    @AppStorage(LyricsSettings.betterLyrics) private var usesBetterLyrics = true
    @AppStorage(LyricsSettings.unison) private var usesUnison = true
    @State private var phase: Phase = .loading

    private var services: [LyricsService] {
        (usesBetterLyrics ? [.betterLyrics] : []) + (usesUnison ? [.unison] : [])
    }

    var body: some View {
        Group {
            switch phase {
            case .loading where player.current != nil: ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            case .loading, .missing: ContentUnavailableView("No lyrics", systemImage: "quote.bubble")
            case .failed(let reason): ContentUnavailableView("Couldn’t load lyrics", systemImage: "wifi.exclamationmark", description: Text(reason))
            case .loaded(let lyrics): LyricsText(lyrics: lyrics, style: style)
            }
        }
        .task(id: Request(videoID: player.current?.videoID, services: services)) {
            guard let track = player.current else { return }
            phase = .loading
            do {
                phase = try await app.lyrics.lyrics(for: track, using: services).map(Phase.loaded) ?? .missing
            } catch where !error.isCancellation {
                phase = .failed(error.localizedDescription)
            } catch {}
        }
    }
}

private struct LyricsText: View {
    let lyrics: Lyrics
    let style: LyricsView.Style
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(LyricsSettings.wordByWord) private var isWordByWord = true
    @AppStorage(LyricsSettings.size) private var size = LyricsSettings.Size.medium
    @AppStorage(LyricsSettings.offset) private var offset = 0.0
    @AppStorage(LyricsSettings.romanizes) private var romanizes = false
    @AppStorage(LyricsSettings.translation) private var translation = ""
    @State private var romanized: [String?] = []
    @State private var translated: [Int: String] = [:]
    @State private var translationRequest: TranslationSession.Configuration?

    var body: some View {
        Group {
            if let theme = app.themes.active { themed(theme) } else { plain }
        }
        .task(id: Extras(lyrics: lyrics, romanizes: romanizes)) {
            romanized = romanizes ? Romanizer.romanize(lyrics.lines.map(\.text)) : []
        }
        .task(id: Extras(lyrics: lyrics, translation: translation)) { await prepareTranslation() }
        .translationTask(translationRequest) { session in await translate(with: session) }
    }

    private func themed(_ theme: ThemeLibrary.Installed) -> some View {
        var extras: [Int: ThemedLyrics.Extra] = [:]
        for index in lyrics.lines.indices {
            let latin = romanized.indices.contains(index) ? romanized[index] : nil
            if latin != nil || translated[index] != nil {
                extras[index] = ThemedLyrics.Extra(latin: latin, translation: translated[index])
            }
        }
        // The renderer's own type is meant for a full screen.
        return ThemedLyrics(
            theme: theme, lyrics: lyrics, extras: extras, isWordByWord: isWordByWord, offset: offset,
            zoom: (style == .panel ? 0.42 : 0.72) * size.scale, player: player
        )
        .background {
            // Themes are written for a dark page.
            if style == .panel { Backdrop(artwork: player.current?.artwork) }
        }
    }

    @ViewBuilder private var plain: some View {
        // Ads have their own clock, so no line is active during one.
        let active = lyrics.isSynced && !player.isAd ? lyrics.activeLine(at: player.time + offset) : nil
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: (style == .panel ? 12 : 20) * size.scale) {
                    ForEach(Array(lyrics.lines.enumerated()), id: \.offset) { index, line in
                        row(line, at: index, isActive: index == active).id(index)
                    }
                    credits.padding(.top, 12)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(style == .panel ? 16 : 32)
                .padding(.vertical, style == .panel ? 0 : 160)
            }
            .scrollIndicators(style == .panel ? .automatic : .never)
            .onChange(of: active, initial: true) { _, line in
                guard let line else { return }
                withAnimation(reduceMotion ? nil : .smooth(duration: 0.5)) { proxy.scrollTo(line, anchor: .center) }
            }
        }
    }

    private struct Extras: Equatable {
        let lyrics: Lyrics
        var romanizes = false
        var translation = ""
    }

    /// Asks for a translation only when the song is in another language that can be translated.
    private func prepareTranslation() async {
        translated = [:]
        translationRequest = nil
        guard !translation.isEmpty else { return }
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(lyrics.lines.map(\.text).joined(separator: "\n"))
        guard let code = recognizer.dominantLanguage?.rawValue else { return }
        let source = Locale.Language(identifier: code), target = Locale.Language(identifier: translation)
        guard source.languageCode != target.languageCode,
              await LyricsSettings.canTranslate(from: source, to: target), !Task.isCancelled else { return }
        translationRequest = TranslationSession.Configuration(source: source, target: target)
    }

    private func translate(with session: TranslationSession) async {
        let requests = Self.requests(for: lyrics.lines.map(\.text))
        // Lines arrive one by one, since a whole song can take a while.
        // Declining the download ends this with an error and leaves the lyrics as they are.
        do {
            for try await response in session.translate(batch: requests) {
                guard let index = response.clientIdentifier.flatMap(Int.init), response.targetText != response.sourceText else { continue }
                translated[index] = response.targetText
            }
        } catch {
            Self.logger.notice("Lyrics translation stopped: \(error.localizedDescription, privacy: .public)")
        }
    }

    private static let logger = Logger(subsystem: "app.liquidmusic", category: "Lyrics")

    private nonisolated static func requests(for lines: [String]) -> sending [TranslationSession.Request] {
        lines.enumerated().filter { !$0.element.isEmpty }.map {
            TranslationSession.Request(sourceText: $0.element, clientIdentifier: String($0.offset))
        }
    }

    /// Romanization and translation, in smaller type under the line.
    @ViewBuilder private func extras(at index: Int) -> some View {
        let latin = romanized.indices.contains(index) ? romanized[index] : nil
        ForEach([latin, translated[index]].compactMap(\.self), id: \.self) { text in
            Text(text).font(.system(size: (style == .panel ? 13 : 18) * size.scale, weight: .medium))
        }
    }

    private var font: Font { .system(size: (style == .panel ? 15 : 28) * size.scale, weight: style == .panel ? .semibold : .bold) }

    @ViewBuilder private func row(_ line: Lyrics.Line, at index: Int, isActive: Bool) -> some View {
        if let start = line.start {
            Button { player.seek(to: max(start - offset, 0)) } label: {
                VStack(alignment: .leading, spacing: 3) {
                    if isActive, isWordByWord, !line.words.isEmpty {
                        SungLine(words: line.words, offset: offset)
                    } else {
                        Text(line.text.isEmpty ? " " : line.text)
                            .opacity(isActive ? 1 : LyricsHighlight.dimmed)
                            .animation(.easeOut(duration: 0.25), value: isActive)
                    }
                    extras(at: index).opacity(isActive ? 0.85 : LyricsHighlight.dimmed)
                }
                .modifier(LineLayout(font: font))
            }
            .buttonStyle(.plain)
        } else {
            VStack(alignment: .leading, spacing: 3) {
                Text(line.text.isEmpty ? " " : line.text)
                extras(at: index).opacity(0.85)
            }
            .modifier(LineLayout(font: font))
            .textSelection(.enabled)
        }
    }

    private var credits: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let source = lyrics.source { Text(source).foregroundStyle(.secondary) }
            ForEach(lyrics.credits, id: \.self) { Link($0.text, destination: $0.url).underline() }
        }
        .font(.callout)
        .foregroundStyle(.primary)
    }

    private struct LineLayout: ViewModifier {
        let font: Font

        func body(content: Content) -> some View {
            content
                .font(font)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
        }
    }
}

/// The line being sung, lighting up as each word is.
private struct SungLine: View {
    let words: [Lyrics.Word]
    let offset: Double
    @Environment(Player.self) private var player

    var body: some View {
        TimelineView(.animation(paused: !player.isPlaying)) { context in
            text.textRenderer(LyricsHighlight(time: player.time(at: context.date) + offset))
        }
    }

    private var text: Text {
        words.reduce(Text(verbatim: "")) { line, word in
            Text("\(line)\(Text(verbatim: word.text).customAttribute(WordTiming(start: word.start, end: word.end)))")
        }
    }
}

private struct WordTiming: TextAttribute {
    let start: TimeInterval
    let end: TimeInterval
}

private struct LyricsHighlight: TextRenderer {
    static let dimmed = 0.45
    let time: TimeInterval

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        for run in layout.flatMap(\.self) {
            var base = context
            base.opacity = Self.dimmed
            base.draw(run)

            guard let timing = run[WordTiming.self], time > timing.start else { continue }
            let progress = min((time - timing.start) / max(timing.end - timing.start, 0.05), 1)
            let bounds = run.typographicBounds.rect
            // Room for descenders and slanted edges.
            var sung = bounds.insetBy(dx: 0, dy: -bounds.height * 0.3)
            sung.size.width *= progress
            if run.layoutDirection == .rightToLeft { sung.origin.x = bounds.maxX - sung.width }
            var bright = context
            if progress < 1 { bright.clip(to: Path(sung)) }
            bright.draw(run)
        }
    }
}
