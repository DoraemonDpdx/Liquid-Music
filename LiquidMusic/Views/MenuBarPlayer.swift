import InnertubeKit
import SwiftUI

/// The player in the menu bar. It stays there with the window closed.
struct MenuBarPlayer: View {
    static let key = "showsMenuBarPlayer"
    static let titleKey = "showsMenuBarTitle"

    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 14) {
            if let track = player.current { song(track) } else {
                Label("Nothing playing", systemImage: "music.note").foregroundStyle(.secondary).frame(maxWidth: .infinity).padding(.vertical, 18)
            }
            Divider()
            HStack {
                Button("Open Liquid Music") { show() }
                Spacer()
                Button("Settings", systemImage: "gearshape") { show(); app.openSettings() }.labelStyle(.iconOnly).help("Settings")
                Button("Quit", systemImage: "power") { NSApp.terminate(nil) }.labelStyle(.iconOnly).help("Quit Liquid Music")
            }
            .buttonStyle(.borderless)
        }
        .padding(16)
        .frame(width: 320)
        .modifier(AccentTint())
    }

    private func song(_ track: Track) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ArtworkView(artwork: track.artwork, width: 60, height: 60, cornerRadius: 8)
                VStack(alignment: .leading, spacing: 3) {
                    Text(track.title).font(.headline).lineLimit(2)
                    if case .failed(let reason) = player.status { Text(reason).font(.callout).lineLimit(2) } else if player.isAd { AdStatus() } else {
                        Text(track.artistLine).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
            Scrubber()
            HStack(spacing: 0) {
                DislikeButton(track: track)
                Spacer(minLength: 0)
                TransportControls(size: 15)
                Spacer(minLength: 0)
                LikeButton(track: track)
            }
            .disabled(player.isAd)
            VolumeSlider()
        }
    }

    private func show() {
        openWindow(id: "main")
        NSApp.activate()
    }
}

struct MenuBarLabel: View {
    let player: Player
    @AppStorage(MenuBarPlayer.titleKey) private var showsTitle = false

    var body: some View {
        if showsTitle, let track = player.current, player.isPlaying {
            // The menu bar has little room.
            let title = track.title.count > 28 ? track.title.prefix(27) + "…" : track.title[...]
            Label { Text(String(title)) } icon: { Image(nsImage: LogoMark.menuBarImage) }.labelStyle(.titleAndIcon)
        } else {
            Image(nsImage: LogoMark.menuBarImage).accessibilityLabel("Liquid Music")
        }
    }
}
