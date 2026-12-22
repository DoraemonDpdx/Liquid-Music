import AppKit
import SwiftUI

/// The soft colour behind the whole window.
enum WindowTint: String, CaseIterable {
    static let key = "windowTint"

    /// Follows the cover of the current song.
    case artwork
    case graphite, ocean, aurora, sunset

    var title: String { rawValue.capitalized }

    /// Nine points of a mesh, from the top left.
    var colors: [Color] {
        switch self {
        case .artwork, .graphite: [.gray, .clear, .clear, .clear, .gray, .clear, .clear, .clear, .gray]
        case .ocean: [.blue, .clear, .teal, .clear, .indigo, .clear, .cyan, .clear, .blue]
        case .aurora: [.green, .clear, .purple, .clear, .teal, .clear, .indigo, .clear, .mint]
        case .sunset: [.orange, .clear, .pink, .clear, .red, .clear, .purple, .clear, .orange]
        }
    }
}

/// The desktop through a blur, washed with colour, so the glass above has something to bend.
struct WindowBackdrop: View {
    @AppStorage(WindowTint.key) private var tint = WindowTint.artwork
    @AppStorage(Interface.key) private var interface = Interface.glass
    @Environment(Player.self) private var player
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        ZStack {
            if interface == .site {
                SiteColor.page
            } else if reduceTransparency {
                Color(nsColor: .windowBackgroundColor)
            } else {
                DesktopBlur()
            }
            if !reduceTransparency, interface == .glass {
                if tint == .artwork, let artwork = player.current?.artwork {
                    GeometryReader { geometry in
                        // A tiny picture, enlarged and blurred, costs far less than blurring a large one.
                        ArtworkView(artwork: artwork, width: 64, height: 64, cornerRadius: 0)
                            .blur(radius: 12)
                            .scaleEffect(max(geometry.size.width, geometry.size.height) / 64 * 1.5)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                    }
                    .clipped()
                    .opacity(scheme == .dark ? 0.34 : 0.26)
                    .transition(.opacity)
                    .id(artwork)
                } else {
                    MeshGradient(width: 3, height: 3, points: [
                        [0, 0], [0.5, 0], [1, 0], [0, 0.5], [0.6, 0.4], [1, 0.5], [0, 1], [0.5, 1], [1, 1],
                    ], colors: tint.colors)
                    .opacity(scheme == .dark ? 0.3 : 0.24)
                }
            }
        }
        .animation(.easeInOut(duration: 0.8), value: player.current?.artwork)
        .animation(.easeInOut(duration: 0.4), value: tint)
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

private struct DesktopBlur: NSViewRepresentable {
    final class BlurView: NSVisualEffectView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            window?.isOpaque = false
            window?.backgroundColor = .clear
        }
    }

    func makeNSView(context: Context) -> BlurView {
        let view = BlurView()
        view.material = .underWindowBackground
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ view: BlurView, context: Context) {}
}

enum Appearance: String, CaseIterable {
    static let key = "appearance"
    case system, light, dark

    var title: String { rawValue.capitalized }

    /// The website layout is always dark, like the website.
    static func applyStored() {
        let stored = UserDefaults.standard.string(forKey: key).flatMap(Appearance.init) ?? .system
        (Interface.current == .site ? .dark : stored).apply()
    }

    private func apply() {
        NSApp.appearance = switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}
