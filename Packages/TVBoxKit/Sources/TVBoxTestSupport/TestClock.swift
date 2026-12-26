import Foundation
import Synchronization

/// A clock the test moves by hand.
public final class TestClock: Sendable {
    public static let start = Date(timeIntervalSince1970: StubConstants.clockStart)
    private let current: Mutex<Date>

    public init(_ now: Date = start) {
        current = Mutex(now)
    }

    public var now: Date { current.withLock { $0 } }

    public func advance(by seconds: TimeInterval) {
        current.withLock { $0 += seconds }
    }

    public func move(to date: Date) {
        current.withLock { $0 = date }
    }
}
