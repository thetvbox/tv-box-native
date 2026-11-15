import Foundation
import Synchronization

/// Fails, slows, or empties the offline reads and saves a UI test names, so each error, retry, wait, and deletion can be checked.
public nonisolated final class OfflineFaults: Sendable {
    /// Per call, in the order named: `-uitest-fail` fails a run and `-uitest-pass` lets one through, so a screen can load then fail.
    private let pending: Mutex<[String: [Bool]]>
    /// Runs `-uitest-slow` holds back a moment, so what shows while a call waits can be seen.
    private let slow: Mutex<[String: Int]>
    /// Runs `-uitest-gone` answers with nothing, as though someone deleted the row on another device.
    private let gone: Mutex<[String: Int]>
    private let delay: Duration

    public convenience init(arguments: [String] = []) {
        self.init(arguments: arguments, delay: .seconds(CoreConstants.uiTestSlowSeconds))
    }

    /// `delay` is how long a slow call waits.
    public init(arguments: [String], delay: Duration) {
        self.delay = delay
        var runs: [String: [Bool]] = [:]
        var waits: [String: Int] = [:]
        var missing: [String: Int] = [:]
        for (flag, call) in zip(arguments, arguments.dropFirst()) {
            if flag == CoreConstants.uiTestFailArgument { runs[call, default: []].append(true) }
            if flag == CoreConstants.uiTestPassArgument { runs[call, default: []].append(false) }
            if flag == CoreConstants.uiTestSlowArgument { waits[call, default: 0] += 1 }
            if flag == CoreConstants.uiTestGoneArgument { missing[call, default: 0] += 1 }
        }
        pending = Mutex(runs)
        slow = Mutex(waits)
        gone = Mutex(missing)
    }

    /// True once for each time a test named this call as gone, so it answers as though the row were deleted.
    public func isGone(_ kind: String = "", function: String = #function) -> Bool {
        Self.takeOne(function + kind, from: gone)
    }

    /// Waits and throws as a test asked for this run of the call; `kind` tells apart calls that share a function name.
    public func failIfAsked(_ kind: String = "", function: String = #function) async throws {
        let call = function + kind
        if Self.takeOne(call, from: slow) { try? await Task.sleep(for: delay) }
        let fails = pending.withLock { runs in
            guard let next = runs[call]?.first else { return false }
            runs[call]?.removeFirst()
            return next
        }
        if fails { throw URLError(.notConnectedToInternet) }
    }

    private static func takeOne(_ call: String, from counts: borrowing Mutex<[String: Int]>) -> Bool {
        counts.withLock { counts in
            guard let left = counts[call], left > 0 else { return false }
            counts[call] = left - 1
            return true
        }
    }
}
