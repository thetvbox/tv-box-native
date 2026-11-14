import Foundation

/// Hears when anyone in the group rates, watches, starts, sets aside, drops, or follows, so the group feed can read itself again.
public nonisolated protocol GroupChangesBackend: Sendable {
    /// One signal per change, for as long as the task reading the stream runs.
    func changes() -> AsyncStream<Void>
}

/// Turns several streams into one signal per element of any of them, ending when the reader stops.
public nonisolated enum ChangeSignals {
    public static func merge<Element: Sendable>(_ streams: [AsyncStream<Element>]) -> AsyncStream<Void> {
        let (signals, continuation) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let task = Task {
            await withDiscardingTaskGroup { group in
                for stream in streams {
                    group.addTask {
                        for await _ in stream { continuation.yield() }
                    }
                }
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in task.cancel() }
        return signals
    }
}
