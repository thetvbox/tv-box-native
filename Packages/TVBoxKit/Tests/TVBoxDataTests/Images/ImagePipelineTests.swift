import CoreGraphics
import Foundation
import ImageIO
import Synchronization
import Testing
import UniformTypeIdentifiers
@testable import TVBoxData

struct ImagePipelineTests {
    private let url = URL(filePath: "/poster.png")
    private static let sourceWidth = 600
    private static let sourceHeight = 900

    @Test func anImageIsShrunkToTheAskedSizeOnItsLongestSide() async throws {
        let loader = FakeImageLoader(data: Self.png(width: Self.sourceWidth, height: Self.sourceHeight))
        let pipeline = ImagePipeline(loader: loader)

        let image = try #require(await pipeline.image(for: url, pixelSize: 192))

        #expect(image.height == 192)
        #expect(image.width == 128)
    }

    @Test func aSecondAskComesFromMemoryWithoutLoadingAgain() async throws {
        let loader = FakeImageLoader(data: Self.png(width: Self.sourceWidth, height: Self.sourceHeight))
        let pipeline = ImagePipeline(loader: loader)
        #expect(pipeline.cachedImage(for: url, pixelSize: 128) == nil)

        _ = await pipeline.image(for: url, pixelSize: 128)
        _ = await pipeline.image(for: url, pixelSize: 128)

        #expect(loader.loads == 1)
        #expect(pipeline.cachedImage(for: url, pixelSize: 128) != nil)
    }

    @Test func anImageMadeAtOneSizeStandsInForAnother() async throws {
        let loader = FakeImageLoader(data: Self.png(width: Self.sourceWidth, height: Self.sourceHeight))
        let pipeline = ImagePipeline(loader: loader)
        #expect(pipeline.latestCachedImage(for: url) == nil)

        _ = await pipeline.image(for: url, pixelSize: 128)
        #expect(pipeline.latestCachedImage(for: url)?.height == 128)

        _ = await pipeline.image(for: url, pixelSize: 256)
        #expect(pipeline.latestCachedImage(for: url)?.height == 256)
    }

    @Test func anImageMadeHereShowsWithoutADownload() throws {
        let loader = FakeImageLoader(data: Data())
        let pipeline = ImagePipeline(loader: loader)
        let made = try #require(ImagePipeline.downsample(Self.png(width: Self.sourceWidth, height: Self.sourceHeight), pixelSize: 128))

        pipeline.keep(made, for: url)

        #expect(pipeline.latestCachedImage(for: url)?.height == 128)
        #expect(loader.loads == 0)
    }

    @Test func viewsAskingAtOnceShareOneDownload() async {
        let loader = FakeImageLoader(data: Self.png(width: Self.sourceWidth, height: Self.sourceHeight), delay: .milliseconds(50))
        let pipeline = ImagePipeline(loader: loader)
        let url = url

        async let first = pipeline.image(for: url, pixelSize: 128)
        async let second = pipeline.image(for: url, pixelSize: 256)
        let images = await [first, second]

        #expect(images.allSatisfy { $0 != nil })
        #expect(loader.loads == 1)
    }

    @Test(.timeLimit(.minutes(1))) func aDownloadNobodyWantsAnyMoreStops() async {
        let loader = FakeImageLoader(data: Self.png(width: Self.sourceWidth, height: Self.sourceHeight), delay: .seconds(30))
        let pipeline = ImagePipeline(loader: loader)
        let url = url

        let asking = Task { await pipeline.image(for: url, pixelSize: 128) }
        while loader.loads == 0 { await Task.yield() }
        asking.cancel()

        #expect(await asking.value == nil)
        while loader.cancellations == 0 { await Task.yield() }
        #expect(loader.cancellations == 1)
    }

    @Test func aFailedOrUnreadableImageGivesNothing() async {
        let failing = ImagePipeline(loader: FakeImageLoader(error: DataError.notFound))
        #expect(await failing.image(for: url, pixelSize: 128) == nil)

        let garbage = ImagePipeline(loader: FakeImageLoader(data: Data("not an image".utf8)))
        #expect(await garbage.image(for: url, pixelSize: 128) == nil)

        let cancelled = ImagePipeline(loader: FakeImageLoader(error: CancellationError()))
        #expect(await cancelled.image(for: url, pixelSize: 128) == nil)
    }

    @Test func sizesAreRoundedUpSoNearbySizesShareAnImage() {
        #expect(ImagePipeline.pixelSize(forPoints: 100, scale: 3) == 320)
        #expect(ImagePipeline.pixelSize(forPoints: 101, scale: 3) == 320)
        #expect(ImagePipeline.pixelSize(forPoints: 0, scale: 3) == 64)
    }

    @Test func theAppsLoaderKeepsImagesInADiskCache() {
        let session = URLSessionImageLoader.makeSession()
        #expect(session.configuration.urlCache != nil)
        #expect(session.configuration.requestCachePolicy == .returnCacheDataElseLoad)
    }

    private static func png(width: Int, height: Int) -> Data {
        let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
        let data = NSMutableData()
        guard let image = context?.makeImage(),
              let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return Data() }
        CGImageDestinationAddImage(destination, image, nil)
        CGImageDestinationFinalize(destination)
        return data as Data
    }
}

private nonisolated final class FakeImageLoader: ImageDataLoader {
    private let result: Result<Data, any Error>
    private let delay: Duration
    private let count = Mutex(0)
    private let stopped = Mutex(0)

    init(data: Data, delay: Duration = .zero) {
        result = .success(data)
        self.delay = delay
    }

    init(error: any Error) {
        result = .failure(error)
        delay = .zero
    }

    var loads: Int { count.withLock { $0 } }
    var cancellations: Int { stopped.withLock { $0 } }

    func data(for url: URL) async throws -> Data {
        count.withLock { $0 += 1 }
        do {
            try await Task.sleep(for: delay)
        } catch {
            stopped.withLock { $0 += 1 }
            throw error
        }
        return try result.get()
    }
}
