import SwiftUI

/// The app icon's five capsules, for places too small for the icon itself.
struct LogoMark: Shape {
    /// Heights and centres in the icon's own drawing. Thinner here, since they can't overlap in one colour.
    private nonisolated static let bars: [(height: CGFloat, center: CGFloat)] = [(330, 556), (560, 470), (700, 536), (520, 588), (310, 484)]

    nonisolated func path(in rect: CGRect) -> Path {
        let scale = min(rect.width / 756, rect.height / 700)
        var path = Path()
        for (index, bar) in Self.bars.enumerated() {
            let x = rect.midX + (CGFloat(index - 2) * 151 - 55) * scale
            let y = rect.midY + (bar.center - 536 - bar.height / 2) * scale
            path.addRoundedRect(in: CGRect(x: x, y: y, width: 110 * scale, height: bar.height * scale), cornerSize: CGSize(width: 55 * scale, height: 55 * scale))
        }
        return path
    }

    /// For the menu bar, which colours it to suit the wallpaper.
    static let menuBarImage: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 16), flipped: true) { rect in
            NSGraphicsContext.current?.cgContext.addPath(LogoMark().path(in: rect).cgPath)
            NSGraphicsContext.current?.cgContext.fillPath()
            return true
        }
        image.isTemplate = true
        return image
    }()
}

/// The icon's colours, left to right.
enum LogoColors {
    static let gradient = LinearGradient(
        colors: [
            Color(red: 1, green: 0.64, blue: 0.3), Color(red: 1, green: 0.36, blue: 0.52), Color(red: 0.79, green: 0.42, blue: 1),
            Color(red: 0.48, green: 0.49, blue: 1), Color(red: 0.3, green: 0.74, blue: 1),
        ],
        startPoint: .leading, endPoint: .trailing
    )
}
