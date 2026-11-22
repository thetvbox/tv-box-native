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

/// One download per URL at a time, shared by every view that asks for it meanwhile, and called off once none of them still wants it.
private actor SharedLoads {
    private var running: [URL: SharedLoad] = [:]

    func data(for url: URL, load: @escaping @Sendable () async throws -> Data) async throws -> Data {
        let task = join(url, load: load)
        return try await withTaskCancellationHandler {
            do {
                let data = try await task.value
                leave(url, task)
                return data
            } catch {
                leave(url, task)
                throw error
            }
        } onCancel: {
            Task { await self.cancelIfAlone(url, task) }
        }
    }

    private func join(_ url: URL, load: @escaping @Sendable () async throws -> Data) -> Task<Data, any Error> {
        if let shared = running[url] {
            running[url]?.waiters += 1
            return shared.task
        }
        let task = Task { try await load() }
        running[url] = SharedLoad(task: task, waiters: 1)
        return task
    }

    private func leave(_ url: URL, _ task: Task<Data, any Error>) {
        guard let shared = running[url], shared.task == task else { return }
        if shared.waiters <= 1 {
            running[url] = nil
        } else {
            running[url]?.waiters -= 1
        }
    }

    /// Stops the download when the view that gave up was the only one waiting for it.
    private func cancelIfAlone(_ url: URL, _ task: Task<Data, any Error>) {
        guard let shared = running[url], shared.task == task, shared.waiters <= 1 else { return }
        task.cancel()
        running[url] = nil
    }
}

/// A download in flight and how many views are waiting for it.
private nonisolated struct SharedLoad {
    let task: Task<Data, any Error>
    var waiters: Int
}
