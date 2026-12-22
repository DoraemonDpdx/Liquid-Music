import ImageIO
import InnertubeKit
import SwiftUI

/// Album art, decoded off the main thread at the size it is shown.
struct ArtworkView: View {
    let artwork: Artwork?
    var width: CGFloat
    var height: CGFloat?
    var cornerRadius: CGFloat = 6
    var isRound = false

    @Environment(\.displayScale) private var scale
    @State private var image: CGImage?

    private var url: URL? { artwork?.url(pixels: Int(max(width, height ?? width) * scale)) }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: isRound ? max(width, height ?? width) / 2 : cornerRadius)
        shape
            .fill(.quaternary)
            .overlay {
                if let image {
                    Image(decorative: image, scale: scale).resizable().scaledToFill()
                } else if url == nil {
                    Image(systemName: "music.note").foregroundStyle(.tertiary)
                }
            }
            .clipShape(shape)
            .frame(width: width, height: height ?? width)
            .task(id: url) {
                guard let url else { image = nil; return }
                if let cached = ImageStore.shared.cached(url) { image = cached; return }
                image = nil
                let pixels = max(width, height ?? width) * scale * 1.8
                image = await ImageStore.shared.image(url, maxPixels: pixels)
                // Not every video has the large picture.
                if image == nil, !Task.isCancelled, let original = artwork?.url, original != url {
                    image = await ImageStore.shared.image(original, maxPixels: pixels)
                }
            }
    }
}

final class ImageStore {
    static let shared = ImageStore()
    private let cache = NSCache<NSURL, CGImage>()

    private init() { cache.countLimit = 600 }

    func cached(_ url: URL) -> CGImage? { cache.object(forKey: url as NSURL) }

    func image(_ url: URL, maxPixels: CGFloat) async -> CGImage? {
        guard let image = await Self.load(url, maxPixels: maxPixels) else { return nil }
        cache.setObject(image, forKey: url as NSURL)
        return image
    }

    @concurrent
    private static func load(_ url: URL, maxPixels: CGFloat) async -> CGImage? {
        guard let (data, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse)?.statusCode ?? 200 == 200,
              let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
