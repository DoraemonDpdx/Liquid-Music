import ActivityKit
import AppIntents
import Foundation

/// What the Live Activity shows. The app and its extension both compile this.
@available(macOS 27.3, *)
nonisolated struct PlaybackActivity: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var title: String
        var artist: String
        var isPlaying: Bool
        /// When the song began and will end, so the bar moves without updates. `nil` while its length is unknown.
        var began: Date?
        var ends: Date?
        /// Where it stands while paused, from 0 to 1.
        var progress: Double
        /// A tiny picture. The extension can't fetch one, and an update may hold only 4 KB.
        var cover: Data?
    }
}

nonisolated enum PlaybackCommand: Sendable { case toggle, next, previous }

/// The buttons on the Live Activity run inside the app, which listens here.
enum PlaybackRemote {
    static var perform: ((PlaybackCommand) -> Void)?
}

@available(macOS 27.3, *)
struct TogglePlaybackIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Play or Pause"
    static let isDiscoverable = false

    @MainActor func perform() async throws -> some IntentResult {
        PlaybackRemote.perform?(.toggle)
        return .result()
    }
}

@available(macOS 27.3, *)
struct NextSongIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Next Song"
    static let isDiscoverable = false

    @MainActor func perform() async throws -> some IntentResult {
        PlaybackRemote.perform?(.next)
        return .result()
    }
}

@available(macOS 27.3, *)
struct PreviousSongIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Previous Song"
    static let isDiscoverable = false

    @MainActor func perform() async throws -> some IntentResult {
        PlaybackRemote.perform?(.previous)
        return .result()
    }
}
