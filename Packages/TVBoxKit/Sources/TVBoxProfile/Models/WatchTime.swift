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
}

/// The show that took the most of a stretch of watching.
public nonisolated struct MostWatchedShow: Equatable, Sendable {
    public let show: ShowRef
    public let minutes: Int

    public init(show: ShowRef, minutes: Int) {
        self.show = show
        self.minutes = minutes
    }

    /// Whole hours, rounded to the nearest but never none.
    public var hours: Int {
        max(Int((Double(minutes) / Double(DataLimits.minutesPerHour)).rounded()), 1)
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
    /// Minutes watched in each month of a year with anything logged, January first.
    private let months: [Int: [Int]]
    private let mostWatched: [WatchTimeScope: MostWatchedShow]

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
        months = byYear.mapValues { Self.monthly($0, calendar: calendar) }
        mostWatched = Self.leaders(summaries: summaries, byYear: byYear, undated: undated)
    }

    /// Minutes watched in each month of the year, January first; empty when nothing is logged in it.
    public func minutesByMonth(in year: Int) -> [Int] {
        months[year] ?? []
    }

    /// The show that took the most time in a stretch; nil when none of its episodes says how long it runs.
    public func mostWatched(in scope: WatchTimeScope) -> MostWatchedShow? {
        mostWatched[scope]
    }

    private static func monthly(_ episodes: [EpisodeWatched], calendar: Calendar) -> [Int] {
        var minutes = Array(repeating: 0, count: ProfileConstants.monthsPerYear)
        for episode in episodes { minutes[calendar.component(.month, from: episode.watchedAt) - 1] += episode.runtimeMinutes ?? 0 }
        return minutes
    }

    /// All time from each show's total, each year from its dated episodes, and Date Unknown from what's left of the undated shows'.
    private static func leaders(
        summaries: [ShowWatchSummary], byYear: [Int: [EpisodeWatched]], undated: [UndatedShowWatchSummary]
    ) -> [WatchTimeScope: MostWatchedShow] {
        var leaders: [WatchTimeScope: MostWatchedShow] = [:]
        let shows = summaries.map { summary in
            let ref = ShowRef(id: summary.showID, name: summary.showName, posterPath: summary.showPosterPath)
            return MostWatchedShow(show: ref, minutes: summary.runtimeMinutesSum)
        }
        leaders[.allTime] = leader(of: shows)
        var dated: [Int: Int] = [:]
        for (year, episodes) in byYear {
            let shows = Dictionary(grouping: episodes, by: \.showID).values.compactMap { episodes -> MostWatchedShow? in
                guard let episode = episodes.first else { return nil }
                let minutes = episodes.reduce(0) { $0 + ($1.runtimeMinutes ?? 0) }
                dated[episode.showID, default: 0] += minutes
                let ref = ShowRef(id: episode.showID, name: episode.showName, posterPath: episode.showPosterPath)
                return MostWatchedShow(show: ref, minutes: minutes)
            }
            leaders[.year(year)] = leader(of: shows)
        }
        let undatedIDs = Set(undated.map(\.showID))
        leaders[.dateUnknown] = leader(of: shows.filter { undatedIDs.contains($0.show.id) }.map {
            MostWatchedShow(show: $0.show, minutes: $0.minutes - dated[$0.show.id, default: 0])
        })
        return leaders
    }

    /// The longest watched, the first by name when two tie, so the card never swaps between them.
    private static func leader(of shows: [MostWatchedShow]) -> MostWatchedShow? {
        shows.filter { $0.minutes > 0 }.max { ($0.minutes, $1.show.name) < ($1.minutes, $0.show.name) }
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
