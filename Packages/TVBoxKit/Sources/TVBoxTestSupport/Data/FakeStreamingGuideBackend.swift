import Foundation
import Synchronization
import TVBoxData

public final class FakeStreamingGuideBackend: StreamingGuideBackend, Sendable {
    private struct State {
        var charts: [ServiceChart]
        var links: [Int: [WatchLink]]
        var failure: DataError?
        var cancels = false
        var chartReads = 0
        var linkReads: [Int] = []
    }

    private let state: Mutex<State>

    public init(charts: [ServiceChart] = [], links: [Int: [WatchLink]] = [:]) {
        state = Mutex(State(charts: charts, links: links))
    }

    public func fail(with failure: DataError?) {
        state.withLock { $0.failure = failure }
    }

    /// Answers the next reads as if the caller's task had been cancelled.
    public func throwCancellation() {
        state.withLock { $0.cancels = true }
    }

    public var chartReads: Int {
        state.withLock { $0.chartReads }
    }

    public var linkReads: [Int] {
        state.withLock { $0.linkReads }
    }

    public func charts(region: String) async throws -> [ServiceChart] {
        try state.withLock { state in
            state.chartReads += 1
            if state.cancels { throw CancellationError() }
            if let failure = state.failure { throw failure }
            return state.charts
        }
    }

    public func links(showID: Int, region: String) async throws -> [WatchLink] {
        try state.withLock { state in
            state.linkReads.append(showID)
            if let failure = state.failure { throw failure }
            return state.links[showID] ?? []
        }
    }
}
