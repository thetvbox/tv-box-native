import Foundation
import Synchronization
import Testing
import TVBoxData
import TVBoxTestSupport

struct CachedStreamingGuideTests {
    private let chart = ServiceChart(
        service: "netflix", name: "Netflix", top: [ChartShow(tmdbID: 1, title: "One")], arriving: [], leaving: []
    )
    private static let secondsPerHour: Double = 3600

    /// A clock the test moves by hand.
    private final class Clock: Sendable {
        private let time = Mutex(Date(timeIntervalSince1970: 0))
        var now: Date { time.withLock { $0 } }
        func advance(hours: Double) { time.withLock { $0 += hours * CachedStreamingGuideTests.secondsPerHour } }
    }

    @Test func chartsAndLinksAreReusedForAFewHoursThenReadAgain() async throws {
        let backend = FakeStreamingGuideBackend(charts: [chart], links: [7: []])
        let clock = Clock()
        let guide = CachedStreamingGuide(backend: backend, lifetime: .seconds(Self.secondsPerHour)) { clock.now }

        #expect(try await guide.charts(region: "us") == [chart])
        #expect(try await guide.charts(region: "us") == [chart])
        _ = try await guide.links(showID: 7, region: "us")
        _ = try await guide.links(showID: 7, region: "us")
        #expect(backend.chartReads == 1)
        #expect(backend.linkReads == [7])

        clock.advance(hours: 2)
        _ = try await guide.charts(region: "us")
        _ = try await guide.links(showID: 7, region: "us")
        #expect(backend.chartReads == 2)
        #expect(backend.linkReads == [7, 7])
    }

    @Test func emptyChartsAndFailuresAreNotKept() async throws {
        let backend = FakeStreamingGuideBackend()
        let guide = CachedStreamingGuide(backend: backend)

        #expect(try await guide.charts(region: "us").isEmpty)
        _ = try await guide.charts(region: "us")
        #expect(backend.chartReads == 2)

        let kept = CachedStreamingGuide(backend: FakeStreamingGuideBackend(charts: [chart]))
        _ = try await kept.charts(region: "us")
        #expect(try await kept.charts(region: "us") == [chart], "The real clock keeps an answer too")

        backend.fail(with: .invalidResponse)
        await #expect(throws: DataError.self) { try await guide.links(showID: 1, region: "us") }
    }
}
