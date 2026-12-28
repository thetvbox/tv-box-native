import Foundation

/// Timing and greeting hours of Home.
nonisolated enum HomeConstants {
    static let staleAfterSeconds: TimeInterval = 600
    /// How many saved shows Home reads the scores of ahead of time: about what its shelf shows and a swipe more.
    static let savedShowsReadAhead = 8
    /// How many finished shows Home looks for a new season of, the most recently finished first.
    static let finishedShowsWatchedFor = 40
    static let morningStartHour = 5
    static let afternoonStartHour = 12
    static let eveningStartHour = 18
    static let subsystem = "com.thetvbox.ios"
    static let logCategory = "home"
}
