import Foundation
import TVBoxData

/// Group changes a test sends by hand; `listeners` counts the streams handed out.
public final class FakeGroupChangesBackend: GroupChangesBackend, @unchecked Sendable {
    public private(set) var listeners = 0
    private var continuations: [AsyncStream<Void>.Continuation] = []

    public init() {}

    public func changes() -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        listeners += 1
        continuations.append(continuation)
        return stream
    }

    /// Signals one change to every listener.
    public func send() {
        continuations.forEach { $0.yield() }
    }

    /// Ends every listener's stream.
    public func finish() {
        continuations.forEach { $0.finish() }
    }
}
