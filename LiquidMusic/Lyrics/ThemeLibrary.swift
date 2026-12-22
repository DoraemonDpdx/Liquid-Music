import Foundation
import InnertubeKit
import Observation

/// The lyrics themes on this Mac, and the marketplace they come from.
@Observable
final class ThemeLibrary {
    struct Installed: Codable, Identifiable {
        let theme: LyricsTheme
        let style: LyricsThemeStyle
        var id: String { theme.id }
    }

    private(set) var installed: [Installed] = []
    private(set) var catalog: [LyricsTheme] = []
    private(set) var stats: [String: LyricsThemeStats] = [:]
    private(set) var installing: Set<String> = []
    /// `nil` draws lyrics the app's own way.
    private(set) var activeID: String? = UserDefaults.standard.string(forKey: "lyricsTheme") {
        didSet { UserDefaults.standard.set(activeID, forKey: "lyricsTheme") }
    }

    @ObservationIgnored private let source = LyricsThemeCatalog()
    private static let folder = URL.applicationSupportDirectory.appending(path: "Liquid Music/Themes")

    init() {
        let files = (try? FileManager.default.contentsOfDirectory(at: Self.folder, includingPropertiesForKeys: nil)) ?? []
        installed = files.filter { $0.pathExtension == "json" }
            .compactMap { try? JSONDecoder().decode(Installed.self, from: Data(contentsOf: $0)) }
            .sorted { $0.theme.title < $1.theme.title }
    }

    var active: Installed? { installed.first { $0.id == activeID } }

    func isInstalled(_ theme: LyricsTheme) -> Bool { installed.contains { $0.id == theme.id } }

    /// The marketplace has another version than the one here.
    func hasUpdate(_ theme: LyricsTheme) -> Bool {
        guard let mine = installed.first(where: { $0.id == theme.id }),
              let latest = catalog.first(where: { $0.id == theme.id }) else { return false }
        return mine.theme.version != latest.version
    }

    func loadCatalog() async throws {
        guard catalog.isEmpty else { return }
        async let counts = try? source.stats()
        catalog = try await source.themes()
        stats = await counts ?? [:]
    }

    /// Downloads a theme, or its update, and starts using it.
    func install(_ theme: LyricsTheme) async throws {
        installing.insert(theme.id)
        defer { installing.remove(theme.id) }
        let item = Installed(theme: theme, style: try await source.style(of: theme))
        try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        try JSONEncoder().encode(item).write(to: Self.file(theme.id), options: .atomic)
        installed.removeAll { $0.id == theme.id }
        installed.append(item)
        installed.sort { $0.theme.title < $1.theme.title }
        activeID = theme.id
    }

    func use(_ id: String?) { activeID = id }

    func remove(_ theme: LyricsTheme) {
        try? FileManager.default.removeItem(at: Self.file(theme.id))
        installed.removeAll { $0.id == theme.id }
        if activeID == theme.id { activeID = nil }
    }

    private static func file(_ id: String) -> URL { folder.appending(path: "\(id).json") }
}
