import AppKit
import SwiftUI

/// The app's accent colour: the Mac's own, a preset, or any colour the user picks.
enum AccentChoice {
    static let key = "accentColor"
    /// Follows System Settings.
    static let automatic = ""

    /// Mid-tones that hold up on both light and dark backgrounds.
    static let presets: [(name: String, hex: String)] = [
        ("Red", "E5484D"), ("Orange", "E8730C"), ("Yellow", "C99A00"), ("Green", "2F9E57"),
        ("Teal", "0E9AA0"), ("Blue", "2F7DE1"), ("Purple", "8B5CD6"), ("Pink", "D6498F"),
    ]

    /// `nil` leaves the system accent in place.
    static func color(_ stored: String) -> Color? {
        guard stored.count == 6, let value = Int(stored, radix: 16) else { return nil }
        return Color(
            .sRGB, red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255
        )
    }

    static func hex(_ color: Color) -> String? {
        guard let rgb = NSColor(color).usingColorSpace(.sRGB) else { return nil }
        let parts = [rgb.redComponent, rgb.greenComponent, rgb.blueComponent].map { Int((min(max($0, 0), 1) * 255).rounded()) }
        return parts.map { String(format: "%02X", $0) }.joined()
    }
}

/// Applies the chosen accent to everything inside, sheets included.
struct AccentTint: ViewModifier {
    @AppStorage(AccentChoice.key) private var accent = AccentChoice.automatic

    @AppStorage(Interface.key) private var interface = Interface.glass

    func body(content: Content) -> some View { content.tint(AccentChoice.color(accent) ?? (interface == .site ? SiteColor.red : nil)) }
}

struct AccentPicker: View {
    @AppStorage(AccentChoice.key) private var accent = AccentChoice.automatic

    var body: some View {
        HStack(spacing: 10) {
            swatch("Match System", hex: AccentChoice.automatic, color: Color(nsColor: .controlAccentColor))
            Divider().frame(height: 18)
            ForEach(AccentChoice.presets, id: \.hex) { preset in
                swatch(preset.name, hex: preset.hex, color: AccentChoice.color(preset.hex) ?? .accentColor)
            }
            Divider().frame(height: 18)
            ColorPicker("Custom color", selection: Binding(
                get: { AccentChoice.color(accent) ?? Color(nsColor: .controlAccentColor) },
                set: { if let hex = AccentChoice.hex($0) { accent = hex } }
            ), supportsOpacity: false)
            .labelsHidden()
            .help("Custom color")
        }
    }

    private func swatch(_ name: String, hex: String, color: Color) -> some View {
        Button { accent = hex } label: {
            Circle()
                .fill(color)
                .frame(width: 24, height: 24)
                .overlay {
                    if accent == hex {
                        Image(systemName: "checkmark").font(.caption.bold()).foregroundStyle(.white)
                    } else if hex == AccentChoice.automatic {
                        Image(systemName: "desktopcomputer").font(.system(size: 9, weight: .bold)).foregroundStyle(.white)
                    }
                }
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(accent == hex ? .isSelected : [])
    }
}
