// Draws the installer window's picture: swift Packaging/background.swift <output.png> <scale> <version>
import AppKit

let scale = CGFloat(Double(CommandLine.arguments[2])!), version = CommandLine.arguments[3]
let size = CGSize(width: 705, height: 504)
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let context = CGContext(data: nil, width: Int(size.width * scale), height: Int(size.height * scale), bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
// Points from the top left, as Finder places icons.
context.translateBy(x: 0, y: size.height * scale)
context.scaleBy(x: scale, y: -scale)

func color(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: alpha)
}
// The app icon's colours.
let hues = CGGradient(colorsSpace: space, colors: [0xFFA24D, 0xFF5C84, 0xC96BFF, 0x7A7DFF, 0x4CBDFF].map { color($0) } as CFArray, locations: nil)!
/// Strokes the current path with those colours, left to right.
func strokeInHues(_ width: CGFloat, _ frame: CGRect) {
    context.saveGState()
    context.setLineWidth(width); context.setLineCap(.round); context.setLineJoin(.round)
    context.replacePathWithStrokedPath(); context.clip()
    context.drawLinearGradient(hues, start: CGPoint(x: frame.minX, y: 0), end: CGPoint(x: frame.maxX, y: 0), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    context.restoreGState()
}

context.setFillColor(color(0xFFFFFF)); context.fill(CGRect(origin: .zero, size: size))
let frame = CGRect(x: 46.5, y: 46, width: 612, height: 412)
let outline = CGPath(roundedRect: frame, cornerWidth: 32, cornerHeight: 32, transform: nil)
let footer: CGFloat = 368, rule: CGFloat = 416

// Drafting paper.
context.saveGState()
context.addPath(outline); context.clip()
context.setLineWidth(0.5); context.setStrokeColor(color(0x8A7DFF, 0.13))
for x in stride(from: frame.minX + 8, to: frame.maxX, by: 8) { context.move(to: CGPoint(x: x, y: frame.minY)); context.addLine(to: CGPoint(x: x, y: frame.maxY)) }
for y in stride(from: frame.minY + 8, to: frame.maxY, by: 8) { context.move(to: CGPoint(x: frame.minX, y: y)); context.addLine(to: CGPoint(x: frame.maxX, y: y)) }
context.strokePath()
context.restoreGState()
for x in stride(from: frame.midX - 272, through: frame.midX + 272, by: 32) {
    for y in stride(from: CGFloat(80), to: footer - 16, by: 32) {
        context.move(to: CGPoint(x: x - 3, y: y)); context.addLine(to: CGPoint(x: x + 3, y: y))
        context.move(to: CGPoint(x: x, y: y - 3)); context.addLine(to: CGPoint(x: x, y: y + 3))
    }
}
strokeInHues(0.75, frame)

context.addPath(outline); strokeInHues(4, frame)
context.move(to: CGPoint(x: frame.minX, y: footer)); context.addLine(to: CGPoint(x: frame.maxX, y: footer)); strokeInHues(2.5, frame)
context.setLineWidth(0.5); context.setStrokeColor(color(0x6A5ACD, 0.45))
context.move(to: CGPoint(x: frame.minX + 2, y: rule)); context.addLine(to: CGPoint(x: frame.maxX - 2, y: rule)); context.strokePath()

// Level with the icons' middles.
context.move(to: CGPoint(x: 317, y: 205)); context.addLine(to: CGPoint(x: 388, y: 205))
context.move(to: CGPoint(x: 375, y: 192)); context.addLine(to: CGPoint(x: 388, y: 205)); context.addLine(to: CGPoint(x: 375, y: 218))
strokeInHues(4, CGRect(x: 310, y: 0, width: 85, height: 0))

NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
/// Centred on `y`, from the left margin or to the right one.
func write(_ text: String, _ font: NSFont, y: CGFloat, atEnd: Bool, tracking: CGFloat = 0) {
    let string = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: NSColor(cgColor: color(0x5B3FD6))!, .kern: tracking])
    let bounds = string.size()
    string.draw(at: CGPoint(x: atEnd ? frame.maxX - 32 - bounds.width : frame.minX + 32, y: y - bounds.height / 2))
}
write("Liquid Music \(version)", .systemFont(ofSize: 22, weight: .semibold), y: 392, atEnd: false, tracking: -0.4)
write("Drag Liquid Music to Applications", .systemFont(ofSize: 12.5), y: 392, atEnd: true)
write("LIQUID MUSIC FOR MACOS", .systemFont(ofSize: 11.5, weight: .semibold), y: 436, atEnd: false, tracking: 0.2)
write("MADE BY DPDX STUDIOS", .systemFont(ofSize: 11.5, weight: .semibold), y: 436, atEnd: true, tracking: 0.2)

try! NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
