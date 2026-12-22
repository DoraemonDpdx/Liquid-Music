import InnertubeKit
import SwiftUI

/// The whole window given over to the current track, over its own artwork.
struct NowPlayingView: View {
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    @AppStorage("nowPlayingLyrics") private var showsLyrics = true
    @AppStorage("nowPlayingVideo") private var showsVideo = false

    var body: some View {
        if let track = player.current {
            GeometryReader { geometry in
                let side = min(geometry.size.width * (showsLyrics ? 0.36 : 0.5), geometry.size.height * 0.54)
                HStack(spacing: 0) {
                    controls(track, side: side).frame(maxWidth: .infinity)
                    if showsLyrics {
                        LyricsView(style: .fullScreen)
                            .frame(width: geometry.size.width * 0.5)
                            .mask {
                                LinearGradient(stops: [
                                    .init(color: .clear, location: 0), .init(color: .black, location: 0.15),
                                    .init(color: .black, location: 0.85), .init(color: .clear, location: 1),
                                ], startPoint: .top, endPoint: .bottom)
                            }
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .overlay(alignment: .topTrailing) { chrome.padding(16) }
            .background { Backdrop(artwork: track.artwork) }
            .environment(\.colorScheme, .dark)
            .onExitCommand { app.showsNowPlaying = false }
        }
    }

    private func controls(_ track: Track, side: CGFloat) -> some View {
        VStack(spacing: 22) {
            let ratio = max(track.artwork?.aspectRatio ?? 1, 1)
            ArtworkView(artwork: track.artwork, width: side, height: side / ratio, cornerRadius: 14)
                .overlay {
                    if player.canShowVideo, showsVideo, app.isInNowPlaying { VideoSlot(player: player, isAd: player.isAd) }
                }
                .shadow(color: .black.opacity(0.35), radius: 30, y: 14)
                .scaleEffect(player.isPlaying || player.canShowVideo && showsVideo ? 1 : 0.94)
                .animation(.smooth(duration: 0.4), value: player.isPlaying)
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(track.title).font(.title2.bold()).lineLimit(1)
                    if player.isAd {
                        AdStatus()
                    } else {
                        ArtistLinks(artists: track.artists).font(.title3).opacity(0.75)
                    }
                }
                Spacer()
                // The picture has YouTube's own button on it.
                if !(player.canShowVideo && showsVideo) { SkipAdButton() }
                if !player.isAd {
                    DislikeButton(track: track).font(.title3)
                    LikeButton(track: track).font(.title3)
                    MoreButton { PlayerMenu(track: track) }.font(.title3)
                }
            }
            Scrubber()
            TransportControls(size: 21)
            VolumeSlider().frame(maxWidth: 220)
        }
        .frame(width: side)
        .contentShape(.rect)
        .contextMenu { PlayerMenu(track: track) }
    }

    private var chrome: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 12) {
                if player.canShowVideo {
                    button(showsVideo ? "Show Cover" : "Show Video", showsVideo ? "play.rectangle.fill" : "play.rectangle") { showsVideo.toggle() }
                }
                if showsVideo, let captions = player.features.captions, player.canShowVideo {
                    button(captions.isOn ? "Hide Captions" : "Show Captions", captions.isOn ? "captions.bubble.fill" : "captions.bubble") {
                        player.setCaptions(!captions.isOn)
                    }
                }
                button(showsLyrics ? "Hide Lyrics" : "Show Lyrics", showsLyrics ? "quote.bubble.fill" : "quote.bubble") {
                    withAnimation(.smooth(duration: 0.35)) { showsLyrics.toggle() }
                }
                button("Full Screen", "arrow.up.left.and.arrow.down.right") { NSApp.keyWindow?.toggleFullScreen(nil) }
                button("Close Now Playing", "chevron.down") { app.showsNowPlaying = false }
            }
            .buttonStyle(.glass)
            // A tint would turn the glass into solid colour.
            .tint(nil)
            .buttonBorderShape(.circle)
            .controlSize(.large)
        }
    }
}

private extension NowPlayingView {
    /// A fixed frame keeps the circles the same size whatever the symbol.
    func button(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).frame(width: 20, height: 20) }
            .help(title)
            .accessibilityLabel(title)
    }
}

/// The current artwork, dark and out of focus.
struct Backdrop: View {
    let artwork: Artwork?

    var body: some View {
        GeometryReader { geometry in
            // A tiny image, enlarged and blurred, costs far less than blurring a large one.
            ArtworkView(artwork: artwork, width: 80, height: 80, cornerRadius: 0)
                .blur(radius: 10)
                .scaleEffect(max(geometry.size.width, geometry.size.height) / 80 * 1.4)
                .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .overlay(.black.opacity(0.5))
        .background(.black)
        .clipped()
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.8), value: artwork)
        .accessibilityHidden(true)
    }
}
