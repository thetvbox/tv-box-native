import Foundation
import Synchronization

/// Fails the offline reads and saves a UI test names, once per mention, so each error view and retry can be checked.
public nonisolated final class OfflineFaults: Sendable {
    public static let shared = OfflineFaults(arguments: ProcessInfo.processInfo.arguments)

    private let remaining: Mutex<[String: Int]>

    public init(arguments: [String]) {
        var counts: [String: Int] = [:]
        for (flag, call) in zip(arguments, arguments.dropFirst()) where flag == CoreConstants.uiTestFailArgument {
            counts[call, default: 0] += 1
        }
        remaining = Mutex(counts)
    }

    /// Throws while a test still wants this call to fail; `kind` tells apart calls that share a function name.
    public func failIfAsked(_ kind: String = "", function: String = #function) throws {
        let call = function + kind
        let fails = remaining.withLock { counts in
            guard let left = counts[call], left > 0 else { return false }
            counts[call] = left - 1
            return true
        }
        if fails { throw URLError(.notConnectedToInternet) }
    }
}
