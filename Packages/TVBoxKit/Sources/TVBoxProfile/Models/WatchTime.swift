import Foundation
import TVBoxData

/// Which stretch of a member's watching the Watch Time card totals.
public nonisolated enum WatchTimeScope: Hashable, Sendable {
    case allTime
    case year(Int)
    case dateUnknown
}

/// How many episodes a stretch of watching held and how long they ran.
public nonisolated struct WatchTimeTotal: Equatable, Sendable {
    public let scope: WatchTimeScope
    public let episodes: Int
    public let minutes: Int

    public init(scope: WatchTimeScope, episodes: Int, minutes: Int) {
        self.scope = scope
        self.episodes = episodes
        self.minutes = minutes
    }

    /// Whole hours, rounded to the nearest.
    public var hours: Int {
        Int((Double(minutes) / Double(DataLimits.minutesPerHour)).rounded())
    }

    /// Whole days of watching, counted only once there are at least two, so a short stretch reads in hours alone.
    public var days: Int? {
        let days = minutes / (DataLimits.minutesPerHour * ProfileConstants.hoursPerDay)
        return days >= ProfileConstants.fewestDaysShown ? days : nil
    }
}

/// A member's watching all time, year by year in their own time zone, and logged without a date.
public nonisolated struct WatchTimeBreakdown: Equatable, Sendable {
    public let allTime: WatchTimeTotal
    /// The year it is now, which the card opens on.
    public let currentYear: Int
    /// Every year with something logged, plus the current one, newest first.
    public let years: [WatchTimeTotal]
    /// Episodes logged without a date, when there are any.
    public let dateUnknown: WatchTimeTotal?
    /// The years and Date Unknown, oldest year first, as the chart's bars read left to right.
    public let bars: [WatchTimeTotal]

    /// Totals each year from the dated episodes, and leaves what the dated ones don't account for to Date Unknown.
    public init(
        summaries: [ShowWatchSummary],
        dated: [EpisodeWatched],
        undated: [UndatedShowWatchSummary],
        currentYear: Int,
        calendar: Calendar = .localGregorian
    ) {
        self.currentYear = currentYear
        let allEpisodes = summaries.reduce(0) { $0 + $1.watchedCount }
        let allMinutes = summaries.reduce(0) { $0 + $1.runtimeMinutesSum }
        allTime = WatchTimeTotal(scope: .allTime, episodes: allEpisodes, minutes: allMinutes)
        var starts = CalendarPeriods(of: .year, calendar: calendar)
        let byStart = Dictionary(grouping: dated) { starts.start(for: $0.watchedAt) }
        let byYear = Dictionary(uniqueKeysWithValues: byStart.map { (calendar.component(.year, from: $0.key), $0.value) })
        let shownYears = Set(byYear.keys).union([currentYear]).sorted(by: >)
        let years = shownYears.map { year in
            let episodes = byYear[year] ?? []
            let minutes = episodes.reduce(0) { $0 + ($1.runtimeMinutes ?? 0) }
            return WatchTimeTotal(scope: .year(year), episodes: episodes.count, minutes: minutes)
        }
        self.years = years
        let undatedEpisodes = undated.reduce(0) { $0 + $1.episodeCount }
        let datedMinutes = years.reduce(0) { $0 + $1.minutes }
        let dateUnknown = undatedEpisodes > 0
            ? WatchTimeTotal(scope: .dateUnknown, episodes: undatedEpisodes, minutes: max(allMinutes - datedMinutes, 0))
            : nil
        self.dateUnknown = dateUnknown
        bars = years.reversed() + (dateUnknown.map { [$0] } ?? [])
    }

    /// The earliest year with anything logged; nil when every episode is undated.
    public var firstYear: Int? {
        guard case let .year(year) = years.last(where: { $0.episodes > 0 })?.scope else { return nil }
        return year
    }

    /// A year's minutes spread over its days, or the days so far in the current one; nil for anything else or under a minute.
    public func minutesADay(in scope: WatchTimeScope, now: Date = .now, calendar: Calendar = .localGregorian) -> Int? {
        guard case let .year(year) = scope, let start = calendar.date(from: DateComponents(year: year)),
              let end = calendar.date(byAdding: .year, value: 1, to: start),
              let days = calendar.dateComponents([.day], from: start, to: year == currentYear ? now : end).day else { return nil }
        let counted = year == currentYear ? days + 1 : days
        let minutes = Int((Double(total(for: scope).minutes) / Double(max(counted, 1))).rounded())
        return minutes > 0 ? minutes : nil
    }

    /// The totals for one stretch; a year with nothing logged reads as zero.
    public func total(for scope: WatchTimeScope) -> WatchTimeTotal {
        switch scope {
        case .allTime: allTime
        case .year: years.first { $0.scope == scope } ?? WatchTimeTotal(scope: scope, episodes: 0, minutes: 0)
        case .dateUnknown: dateUnknown ?? WatchTimeTotal(scope: scope, episodes: 0, minutes: 0)
        }
    }
}
