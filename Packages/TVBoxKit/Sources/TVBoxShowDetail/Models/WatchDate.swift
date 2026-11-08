import Foundation

/// When an episode was watched: now, on a day the member picks, or at a time they don't remember.
public nonisolated enum WatchDate: Equatable, Sendable {
    case now
    case on(Date)
    case unknown
}
