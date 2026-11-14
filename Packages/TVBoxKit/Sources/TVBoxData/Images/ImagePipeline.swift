import CoreGraphics
import Foundation
import ImageIO
import os

/// Fetches artwork once, shrinks it to its drawn size, and keeps it in memory, so scrolling never decodes a full-size image.
public nonisolated final class ImagePipeline: Sendable {
    private let loader: any ImageDataLoader
    private let memory: ImageMemoryCache
    private let loads = SharedLoads()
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

    /// The image shrunk to `pixelSize` on its longest side, or nil when it can't be loaded or read.
    @concurrent
    public func image(for url: URL, pixelSize: Int) async -> CGImage? {
        let key = Self.key(url, pixelSize)
        if let cached = memory.image(forKey: key) { return cached }
        do {
            let loader = loader
            let data = try await loads.data(for: url) { try await loader.data(for: url) }
            guard let image = Self.downsample(data, pixelSize: pixelSize) else { return nil }
            memory.store(image, forKey: key)
            return image
        } catch {
            if !DataError.isCancellation(error) {
                logger.error("An image failed to load: \(error.localizedDescription, privacy: .public)")
            }
            return nil
        }
    }

    /// Decodes straight to the smaller size, so the full-size bitmap never sits in memory.
    static func downsample(_ data: Data, pixelSize: Int) -> CGImage? {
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

    init(costLimit: Int) {
        cache.totalCostLimit = costLimit
    }

    func image(forKey key: String) -> CGImage? {
        cache.object(forKey: key as NSString)
    }

    func store(_ image: CGImage, forKey key: String) {
        cache.setObject(image, forKey: key as NSString, cost: image.bytesPerRow * image.height)
    }
}

/// One download per URL at a time, shared by every view that asks for it meanwhile.
private actor SharedLoads {
    private var running: [URL: Task<Data, any Error>] = [:]

    func data(for url: URL, load: @escaping @Sendable () async throws -> Data) async throws -> Data {
        if let task = running[url] { return try await task.value }
        let task = Task { try await load() }
        running[url] = task
        defer { running[url] = nil }
        return try await task.value
    }
}
