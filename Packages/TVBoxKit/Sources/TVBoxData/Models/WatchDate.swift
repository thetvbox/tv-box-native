import Foundation

/// When an episode was watched: now, on a day the member picks, or at a time they don't remember.
public nonisolated enum WatchDate: Equatable, Sendable {
    case now
    case on(Date)
    case unknown

    /// The moment to record: the picked day, or now for the other two.
    public func day(now: Date) -> Date {
        if case .on(let date) = self { return date }
        return now
    }
}
