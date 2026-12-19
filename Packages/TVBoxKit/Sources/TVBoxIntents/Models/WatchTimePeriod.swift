import AppIntents
import Foundation

/// Which stretch of the member's diary Siri totals: this year, last year, or everything.
public enum WatchTimePeriod: String, AppEnum, Sendable {
    case thisYear
    case lastYear
    case allTime

    public static let typeDisplayRepresentation: TypeDisplayRepresentation = "Period"
    public static let caseDisplayRepresentations: [WatchTimePeriod: DisplayRepresentation] = [
        .thisYear: "This Year",
        .lastYear: "Last Year",
        .allTime: "All Time"
    ]

    /// The calendar year the period covers, or nil for all time.
    public func year(now: Date, calendar: Calendar = .current) -> Int? {
        let current = calendar.component(.year, from: now)
        switch self {
        case .thisYear: return current
        case .lastYear: return current - 1
        case .allTime: return nil
        }
    }
}

/// How much the member watched in a period: episodes and minutes, and the year when it's one year.
public struct WatchTimeSummary: Equatable, Sendable {
    public let episodes: Int
    public let minutes: Int
    public let year: Int?

    public init(episodes: Int, minutes: Int, year: Int?) {
        self.episodes = episodes
        self.minutes = minutes
        self.year = year
    }

    /// Whole hours, rounded, as the profile shows them.
    var hours: Int {
        Int((Double(minutes) / Double(IntentsConstants.minutesPerHour)).rounded())
    }
}
