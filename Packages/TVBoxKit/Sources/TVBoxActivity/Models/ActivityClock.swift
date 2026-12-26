import Foundation

/// The calendar days are grouped by, the current time, and how Activity waits, so tests can set each.
public nonisolated struct ActivityClock: Sendable {
    let calendar: Calendar
    let now: @Sendable () -> Date
    let sleep: @Sendable (Duration) async throws -> Void

    public init(
        calendar: Calendar = .autoupdatingCurrent,
        now: @escaping @Sendable () -> Date = { .now },
        sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    ) {
        self.calendar = calendar
        self.now = now
        self.sleep = sleep
    }
}
