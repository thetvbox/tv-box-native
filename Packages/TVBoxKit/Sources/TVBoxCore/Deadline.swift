import Foundation

/// Runs work that must not hold the app up for long, like the network calls made on the way out of an account.
public nonisolated enum Deadline {
    /// Thrown when the work took longer than allowed; the work itself is cancelled.
    public struct Missed: Error, Equatable {}

    /// How long signing out waits on the network before leaving anyway.
    public static let signOut = Duration.seconds(signOutSeconds)
    private static let signOutSeconds = 5

    /// The work's result, or `Missed` once `limit` passes first.
    public static func run<Value: Sendable>(
        within limit: Duration,
        _ work: @escaping @Sendable () async throws -> Value
    ) async throws -> Value {
        try await withThrowingTaskGroup(of: Value?.self) { group in
            group.addTask { try await work() }
            group.addTask {
                try await Task.sleep(for: limit)
                return nil
            }
            defer { group.cancelAll() }
            // Whichever finishes first decides: the work's value, or nothing from the timer.
            guard case .some(.some(let value)) = try await group.next() else { throw Missed() }
            return value
        }
    }
}
