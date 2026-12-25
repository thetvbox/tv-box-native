import CoreGraphics
import Foundation
import ImageIO
import os

/// Fetches artwork once, shrinks it to its drawn size, and keeps it in memory, so scrolling never decodes a full-size image.
public nonisolated final class ImagePipeline: Sendable {
    private let loader: any ImageDataLoader
    private let memory: ImageMemoryCache
    private let loads = SharedLoads<URL, Data>()
    private let logger = Logger(subsystem: DataLog.subsystem, category: DataLog.imageCategory)

    public init(loader: any ImageDataLoader = URLSessionImageLoader(), memoryLimit: Int = ImageConstants.memoryCostLimit) {
        self.loader = loader
        memory = ImageMemoryCache(costLimit: memoryLimit)
    }

    /// The pixel size to ask for: the drawn size at the screen's scale, rounded up so nearby sizes share one image.
    public static func pixelSize(forPoints points: CGFloat, scale: CGFloat) -> Int {
        let pixels = Int((points * scale).rounded(.up))
        let step = ImageConstants.pixelStep
        return max(step, (pixels + step - 1) / step * step)
    }

    /// An image already in memory, for drawing at once without a placeholder.
    public func cachedImage(for url: URL, pixelSize: Int) -> CGImage? {
        memory.image(forKey: Self.key(url, pixelSize))
    }

    /// An image already in memory at the size it was last made, to stand in at once until the right size is known or ready.
    public func latestCachedImage(for url: URL) -> CGImage? {
        memory.latestKey(for: url).flatMap(memory.image(forKey:))
    }

    /// The image shrunk to `pixelSize` on its longest side, or nil when it can't be loaded or read.
    @concurrent
    public func image(for url: URL, pixelSize: Int) async -> CGImage? {
        let key = Self.key(url, pixelSize)
        if let cached = memory.image(forKey: key) { return cached }
        do {
            let loader = loader
            let data = try await loads.value(for: url) { try await loader.data(for: url) }
            guard let image = Self.downsample(data, pixelSize: pixelSize) else { return nil }
            memory.store(image, forKey: key, url: url)
            return image
        } catch {
            if !DataError.isCancellation(error) {
                logger.error("An image failed to load: \(error.localizedDescription, privacy: .public)")
            }
            return nil
        }
    }

    /// Keeps an image made here, so it shows at once wherever its address does, without waiting to be downloaded back.
    public func keep(_ image: CGImage, for url: URL) {
        memory.store(image, forKey: Self.key(url, max(image.width, image.height)), url: url)
    }

    /// Decodes straight to the smaller size, so the full-size bitmap never sits in memory.
    public static func downsample(_ data: Data, pixelSize: Int) -> CGImage? {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions) else { return nil }
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: pixelSize
        ] as CFDictionary
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options)
    }

    private static func key(_ url: URL, _ pixelSize: Int) -> String {
        "\(url.absoluteString)\(ImageConstants.keySeparator)\(pixelSize)"
    }
}

/// Decoded images by URL and size, dropped first when memory runs low.
private nonisolated final class ImageMemoryCache: @unchecked Sendable {
    private let cache = NSCache<NSString, CGImage>()
    /// The key each URL's image was last stored under.
    private let latest = NSCache<NSURL, NSString>()

    init(costLimit: Int) {
        cache.totalCostLimit = costLimit
    }

    func image(forKey key: String) -> CGImage? {
        cache.object(forKey: key as NSString)
    }

    func latestKey(for url: URL) -> String? {
        latest.object(forKey: url as NSURL) as String?
    }

    func store(_ image: CGImage, forKey key: String, url: URL) {
        cache.setObject(image, forKey: key as NSString, cost: image.bytesPerRow * image.height)
        latest.setObject(key as NSString, forKey: url as NSURL)
    }
}
