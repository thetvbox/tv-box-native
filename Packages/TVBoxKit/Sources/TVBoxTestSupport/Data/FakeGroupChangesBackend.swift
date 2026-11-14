import Foundation
import TVBoxData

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

    public func send() {
        continuations.forEach { $0.yield() }
    }

    public func finish() {
        continuations.forEach { $0.finish() }
    }
}
