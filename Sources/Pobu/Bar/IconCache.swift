import AppKit

/// Draws file icons ahead of time, because a first draw is too slow to do while typing.
@MainActor
final class IconCache {
    static let shared = IconCache()

    /// Twice the row icon size, for Retina screens.
    private nonisolated static let pixelSize = 56

    private var images: [URL: NSImage] = [:]

    func image(for url: URL) -> NSImage {
        if let image = images[url] { return image }
        return store(Self.render(url), for: url)
    }

    func isCached(_ url: URL) -> Bool {
        images[url] != nil
    }

    /// Renders the icons off the main thread and stores them in one batch.
    @discardableResult
    func warmUp(_ urls: [URL]) -> Task<Void, Never> {
        Task.detached(priority: .userInitiated) {
            let rendered = urls.map { ($0, Self.render($0)) }
            await MainActor.run {
                for (url, image) in rendered {
                    _ = self.store(image, for: url)
                }
            }
        }
    }

    private func store(_ rendered: CGImage?, for url: URL) -> NSImage {
        let image =
            rendered.map { NSImage(cgImage: $0, size: .zero) }
            ?? NSWorkspace.shared.icon(forFile: url.path)
        images[url] = image
        return image
    }

    private nonisolated static func render(_ url: URL) -> CGImage? {
        var rect = CGRect(x: 0, y: 0, width: pixelSize, height: pixelSize)
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        guard let source = icon.cgImage(forProposedRect: &rect, context: nil, hints: nil),
            let context = CGContext(
                data: nil, width: pixelSize, height: pixelSize, bitsPerComponent: 8,
                bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else {
            return nil
        }
        context.interpolationQuality = .high
        context.draw(source, in: CGRect(x: 0, y: 0, width: pixelSize, height: pixelSize))
        return context.makeImage()
    }
}
