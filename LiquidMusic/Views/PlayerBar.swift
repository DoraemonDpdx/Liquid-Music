import InnertubeKit
import SwiftUI

/// The mini player: a floating glass bar that is there with or without music.
/// Everything on it uses plain fills, since glass can't sit on glass.
struct PlayerBar: View {
    static let height: CGFloat = 60
    static let margin: CGFloat = 12

    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player

    var body: some View {
        // The title matters more than the secondary controls, which the menus also offer.
        ViewThatFits(in: .horizontal) {
            layout(titleWidth: 260, showsModes: true, showsVolume: true)
            layout(titleWidth: 260, showsModes: true, showsVolume: false)
            layout(titleWidth: 220, showsModes: false, showsVolume: false)
            layout(titleWidth: 80, showsModes: false, showsVolume: false)
        }
        .padding(.horizontal, 18)
        .frame(height: Self.height)
        .frame(maxWidth: 900)
        .glassEffect(.regular, in: .rect(cornerRadius: 26))
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Mini player")
    }

    private func layout(titleWidth: CGFloat, showsModes: Bool, showsVolume: Bool) -> some View {
        HStack(spacing: 16) {
            TransportControls(size: 15, showsModes: showsModes).disabled(player.current == nil)
            nowPlaying.frame(minWidth: titleWidth, idealWidth: titleWidth, maxWidth: .infinity)
            trailing(showsVolume: showsVolume, showsDislike: showsModes)
        }
    }

    @ViewBuilder private var nowPlaying: some View {
        if let track = player.current {
            HStack(spacing: 12) {
                Button { app.showsNowPlaying = true } label: {
                    ArtworkView(artwork: track.artwork, width: 42, cornerRadius: 8)
                }
                .buttonStyle(.plain)
                .help("Show Now Playing")
                .accessibilityLabel("Show Now Playing")

                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 6) {
                        Text(track.title).fontWeight(.semibold).lineLimit(1)
                        if track.isExplicit { ExplicitBadge() }
                    }
                    status(track).font(.callout)
                    Scrubber(showsTimes: false).padding(.top, 3)
                }
            }
            .contentShape(.rect)
            .contextMenu { PlayerMenu(track: track) }
        } else {
            HStack(spacing: 12) {
                ArtworkView(artwork: nil, width: 42, cornerRadius: 8).accessibilityHidden(true)
                Group {
                    if case .failed(let reason) = player.status { failure(reason) } else {
                        Text(player.isLoading ? "Loading…" : "Not Playing")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    @ViewBuilder private func status(_ track: Track) -> some View {
        if case .failed(let reason) = player.status {
            failure(reason)
        } else if player.isAd {
            AdStatus()
        } else {
            ArtistLinks(artists: track.artists)
        }
    }

    private func failure(_ reason: String) -> some View {
        Label(reason, systemImage: "exclamationmark.triangle.fill").lineLimit(1).help(reason)
    }

    private func trailing(showsVolume: Bool, showsDislike: Bool) -> some View {
        HStack(spacing: 12) {
            SkipAdButton()
            if let track = player.current, !player.isAd {
                if showsDislike { DislikeButton(track: track) }
                LikeButton(track: track)
                Button { app.addToPlaylist(track) } label: {
                    Image(systemName: "plus").frame(width: 26, height: 26).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .help("Add to Playlist…")
                .accessibilityLabel("Add to Playlist")
                MoreButton { PlayerMenu(track: track) }
            }
            if showsVolume { VolumeSlider().frame(width: 116) }
            PanelButton(panel: .lyrics, title: "Lyrics", symbol: "quote.bubble")
            PanelButton(panel: .queue, title: "Up Next", symbol: "list.bullet")
        }
    }
}

struct AdStatus: View {
    @Environment(Player.self) private var player

    var body: some View {
        let left = player.duration.map { max($0 - player.time, 0) }
        Text(left.map { "Advertisement, \(TimeFormat.clock($0)) left" } ?? "Advertisement")
            .monospacedDigit()
            .lineLimit(1)
    }
}

struct TransportControls: View {
    let size: CGFloat
    var showsModes = true
    @Environment(Player.self) private var player

    var body: some View {
        HStack(spacing: size * 0.6) {
            if showsModes {
                button("Shuffle", "shuffle", scale: 0.85, isOn: player.queue.isShuffled) { player.toggleShuffle() }
            }
            button("Previous", "backward.fill") { player.skipBack() }.disabled(!player.canSkip)
            Button { player.togglePlayback() } label: {
                ZStack {
                    if player.isLoading {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: size * 1.5))
                            .contentTransition(.symbolEffect(.replace))
                    }
                }
                .frame(width: size * 2.3, height: size * 2.3)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(player.isPlaying || player.isLoading ? "Pause" : "Play")
            button("Next", "forward.fill") { player.skipForward() }.disabled(!player.canSkip)
            if showsModes {
                button(
                    "Repeat", player.queue.repeatMode == .one ? "repeat.1" : "repeat", scale: 0.85,
                    isOn: player.queue.repeatMode != .off
                ) { player.cycleRepeat() }
            }
        }
    }

    private func button(_ title: String, _ symbol: String, scale: CGFloat = 1, isOn: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * scale, weight: .semibold))
                .foregroundStyle(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .frame(width: size * 1.8, height: size * 1.8)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

struct LikeButton: View {
    let track: Track
    @Environment(\.isSite) private var isSite
    @Environment(AppModel.self) private var app

    var body: some View {
        let liked = app.isLiked(track)
        let symbol = isSite ? "hand.thumbsup" : "heart"
        Button { app.toggleLike(track) } label: {
            Image(systemName: liked ? symbol + ".fill" : symbol)
                .foregroundStyle(liked ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 26, height: 26)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(liked ? "Remove Like" : "Like")
        .accessibilityLabel(liked ? "Remove Like" : "Like")
    }
}

struct DislikeButton: View {
    let track: Track
    @Environment(AppModel.self) private var app

    var body: some View {
        let isOn = app.isDisliked(track)
        Button { app.toggleDislike(track) } label: {
            Image(systemName: isOn ? "hand.thumbsdown.fill" : "hand.thumbsdown")
                .foregroundStyle(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 26, height: 26)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(isOn ? "Remove Dislike" : "Dislike")
        .accessibilityLabel(isOn ? "Remove Dislike" : "Dislike")
    }
}

struct PanelButton: View {
    let panel: AppModel.Panel
    let title: String
    let symbol: String
    @Environment(AppModel.self) private var app

    var body: some View {
        let isOpen = app.panel == panel
        Button { app.togglePanel(panel) } label: {
            Image(systemName: symbol)
                .foregroundStyle(isOpen ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .frame(width: 26, height: 26)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isOpen ? .isSelected : [])
    }
}

struct VolumeSlider: View {
    @Environment(Player.self) private var player

    var body: some View {
        @Bindable var player = player
        HStack(spacing: 6) {
            Button { player.toggleMute() } label: {
                Image(systemName: player.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill", variableValue: player.volume)
                    .font(.callout)
                    .frame(width: 22, height: 26)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .help(player.isMuted ? "Unmute" : "Mute")
            .accessibilityLabel(player.isMuted ? "Unmute" : "Mute")
            BarSlider(value: player.volume, total: 1, label: "Volume", spoken: player.volume.formatted(.percent.precision(.fractionLength(0))), step: 0.1, isContinuous: true) {
                player.volume = $0
            }
        }
    }
}

struct Scrubber: View {
    var showsTimes = true
    @Environment(Player.self) private var player

    var body: some View {
        let duration = player.duration ?? 0
        VStack(spacing: 6) {
            BarSlider(
                value: player.time, total: duration, label: "Position",
                spoken: "\(TimeFormat.clock(player.time)) of \(TimeFormat.clock(duration))", step: 10
            ) { player.seek(to: $0) }
                .disabled(player.isAd || duration == 0)
            if showsTimes {
                HStack {
                    Text(TimeFormat.clock(player.time))
                    Spacer()
                    Text("-" + TimeFormat.clock(max(duration - player.time, 0)))
                }
                .font(.callout.monospacedDigit())
            }
        }
    }
}

/// A slim track that grows under the pointer. Commits when released, or continuously for volume.
struct BarSlider: View {
    let value: Double
    let total: Double
    let label: String
    let spoken: String
    let step: Double
    var isContinuous = false
    var fill: Color = .primary.opacity(0.85)
    let onChange: (Double) -> Void

    @Environment(\.isEnabled) private var isEnabled
    @State private var dragged: Double?
    @State private var isHovered = false

    var body: some View {
        let shown = dragged ?? value
        let isActive = isEnabled && (isHovered || dragged != nil)
        GeometryReader { geometry in
            let fraction = total > 0 ? min(max(shown / total, 0), 1) : 0
            Capsule()
                .fill(.primary.opacity(0.18))
                .overlay(alignment: .leading) {
                    Rectangle().fill(fill).frame(width: geometry.size.width * fraction)
                }
                .clipShape(.capsule)
                .frame(height: isActive ? 6 : 4)
                .frame(maxHeight: .infinity)
                .contentShape(.rect)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { drag in
                            let new = min(max(drag.location.x / max(geometry.size.width, 1), 0), 1) * total
                            dragged = new
                            if isContinuous { onChange(new) }
                        }
                        .onEnded { _ in
                            if let dragged, !isContinuous { onChange(dragged) }
                            dragged = nil
                        }
                )
        }
        .frame(height: 12)
        .animation(.easeOut(duration: 0.15), value: isActive)
        .onHover { isHovered = $0 }
        .accessibilityElement()
        .accessibilityLabel(label)
        .accessibilityValue(spoken)
        .accessibilityAdjustableAction { direction in
            let change = direction == .increment ? step : -step
            onChange(min(max(value + change, 0), total))
        }
    }
}
