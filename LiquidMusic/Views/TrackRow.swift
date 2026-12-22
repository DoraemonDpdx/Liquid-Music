import InnertubeKit
import SwiftUI

struct TrackRow: View {
    enum Style: Equatable {
        case full, compact, album(number: Int)
        /// Says what kind of result it is, since a search mixes them.
        case result
    }

    /// What a row can do to the playlist it's in.
    struct Edits {
        let remove: () -> Void
        let moveUp: (() -> Void)?
        let moveDown: (() -> Void)?
    }

    let track: Track
    let style: Style
    var edits: Edits?
    let play: () -> Void

    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    @State private var isHovered = false

    private var isCurrent: Bool { player.current?.videoID == track.videoID }

    var body: some View {
        HStack(spacing: 12) {
            Button(action: play) { leading }
                .buttonStyle(.plain)
                .accessibilityLabel("Play \(track.title)")

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(track.title)
                        .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                        .lineLimit(1)
                    if track.isExplicit { ExplicitBadge() }
                    DownloadBadge(track: track)
                }
                HStack(spacing: 0) {
                    if style == .result, let kind = track.kind { Text(kind + " • ") }
                    ArtistLinks(artists: track.artists)
                    if style == .result, let plays = track.playCount { Text(" • " + plays).lineLimit(1) }
                }
                .font(.callout)
                .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if style == .full || style == .result, let album = track.album {
                LinkText(album)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: 220, alignment: .leading)
            }

            if style != .compact {
                Button(app.isLiked(track) ? "Remove Like" : "Like", systemImage: app.isLiked(track) ? "heart.fill" : "heart") {
                    app.toggleLike(track)
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.plain)
                .foregroundStyle(app.isLiked(track) ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                .opacity(isHovered || app.isLiked(track) ? 1 : 0)

                Text(track.duration.map(TimeFormat.clock) ?? "")
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 52, alignment: .trailing)
            }
            // Built only under the pointer, since a menu per row is slow in long lists.
            Group {
                if isHovered { MoreButton { TrackMenu(track: track, edits: edits) } } else { Color.clear.accessibilityHidden(true) }
            }
            .frame(width: 24, height: 24)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(.quaternary.opacity(isHovered ? 0.6 : 0), in: .rect(cornerRadius: 8))
        .contentShape(.rect)
        .onTapGesture(count: 2, perform: play)
        .onHover { isHovered = $0 }
        .contextMenu { TrackMenu(track: track, edits: edits) }
        .disabled(!track.isPlayable)
        .opacity(track.isPlayable ? 1 : 0.4)
    }

    @ViewBuilder private var leading: some View {
        if case .album(let number) = style {
            ZStack {
                if isHovered { Image(systemName: "play.fill") } else if isCurrent { nowPlayingSymbol } else {
                    Text("\(number)").monospacedDigit().foregroundStyle(.secondary)
                }
            }
            .frame(width: 28, height: 32)
            .contentShape(.rect)
        } else {
            ArtworkView(artwork: track.artwork, width: 40, cornerRadius: 5)
                .overlay {
                    if isHovered || isCurrent {
                        RoundedRectangle(cornerRadius: 5).fill(.black.opacity(0.45))
                        Group {
                            if isHovered { Image(systemName: "play.fill") } else { nowPlayingSymbol }
                        }
                        .foregroundStyle(.white)
                    }
                }
        }
    }

    private var nowPlayingSymbol: some View {
        Image(systemName: "waveform")
            .symbolEffect(.variableColor.iterative, isActive: player.isPlaying)
            .accessibilityLabel("Now playing")
    }
}

struct LinkText: View {
    let link: LinkedText
    @Environment(AppModel.self) private var app
    @State private var isHovered = false

    init(_ link: LinkedText) { self.link = link }

    var body: some View {
        if let endpoint = link.endpoint {
            Button { app.open(endpoint) } label: { Text(link.text).underline(isHovered).lineLimit(1) }
                .buttonStyle(.plain)
                .onHover { isHovered = $0 }
        } else {
            Text(link.text).lineLimit(1)
        }
    }
}

struct ArtistLinks: View {
    let artists: [LinkedText]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) {
                ForEach(Array(artists.enumerated()), id: \.offset) { index, artist in
                    if index > 0 { Text(", ") }
                    LinkText(artist)
                }
            }
            .fixedSize()
            // Too long for separate links. The context menu still reaches each artist.
            Text(artists.map(\.text).joined(separator: ", ")).lineLimit(1)
        }
    }
}

struct ExplicitBadge: View {
    var body: some View {
        Image(systemName: "e.square.fill")
            .font(.caption)
            .foregroundStyle(.secondary)
            .accessibilityLabel("Explicit")
    }
}

enum TimeFormat {
    static func clock(_ time: TimeInterval) -> String {
        Duration.seconds(time.rounded(.down)).formatted(.time(pattern: time >= 3600 ? .hourMinuteSecond : .minuteSecond))
    }
}
