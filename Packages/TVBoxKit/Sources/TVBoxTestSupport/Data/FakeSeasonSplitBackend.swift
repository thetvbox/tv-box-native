import Foundation
import Synchronization
import TVBoxData

/// In-memory season splits; it counts reads and can be told to fail.
public final class FakeSeasonSplitBackend: SeasonSplitBackend, Sendable {
    private struct State {
        var splits: [Int: [SeasonSplit]]
        var failure: DataError?
        var bulkFailure: DataError?
        var recordFailure: DataError?
        var singleReads: [Int] = []
        var bulkReads: [[Int]] = []
        var recorded: [Int: [SeasonSplit]] = [:]
    }

    private let state: Mutex<State>

    public init(splits: [Int: [SeasonSplit]] = [:]) {
        state = Mutex(State(splits: splits))
    }

    public func fail(with failure: DataError?) {
        state.withLock { $0.failure = failure }
    }

    public func failBulkReads(with failure: DataError?) {
        state.withLock { $0.bulkFailure = failure }
    }

    public func failRecording(with failure: DataError?) {
        state.withLock { $0.recordFailure = failure }
    }

    /// Show IDs read one at a time, in order.
    public var singleReads: [Int] {
        state.withLock { $0.singleReads }
    }

    /// Show IDs read together, one list per request.
    public var bulkReads: [[Int]] {
        state.withLock { $0.bulkReads }
    }

    /// Splits recorded per show.
    public var recorded: [Int: [SeasonSplit]] {
        state.withLock { $0.recorded }
    }

    public func fetch(showID: Int) async throws -> [SeasonSplit] {
        try state.withLock { state in
            state.singleReads.append(showID)
            if let failure = state.failure { throw failure }
            return state.splits[showID] ?? []
        }
    }

    public func fetch(showIDs: [Int]) async throws -> [Int: [SeasonSplit]] {
        try state.withLock { state in
            state.bulkReads.append(showIDs.sorted())
            if let failure = state.failure ?? state.bulkFailure { throw failure }
            return state.splits.filter { showIDs.contains($0.key) }
        }
    }

    public func record(showID: Int, splits: [SeasonSplit]) async throws {
        try state.withLock { state in
            if let failure = state.recordFailure { throw failure }
            state.recorded[showID, default: []] += splits
            state.splits[showID, default: []] += splits
        }
    }
}
