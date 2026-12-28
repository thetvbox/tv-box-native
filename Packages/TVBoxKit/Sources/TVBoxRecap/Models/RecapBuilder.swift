import Foundation
import TVBoxData

/// Works out which years have activity and what each one held.
public nonisolated enum RecapBuilder {
    /// Every year with a dated watch, rating, or rewatch, newest first.
    public static func years(in source: RecapSource, calendar: Calendar) -> [Int] {
        let rated = source.ratings.map(\.ratedAt) + source.seasonRatings.map(\.ratedAt)
        let dates = rated + source.watched.map(\.watchedAt) + source.rewatches.map(\.rewatchedAt)
        var periods = CalendarPeriods(of: .year, calendar: calendar)
        return Set(dates.map { periods.start(for: $0) }).map { calendar.component(.year, from: $0) }.sorted(by: >)
    }

    public static func recap(year: Int, from source: RecapSource, calendar: Calendar) -> YearRecap {
        let span = calendar.date(from: DateComponents(year: year)).flatMap { calendar.dateInterval(of: .year, for: $0) }
        let inYear: (Date) -> Bool = { date in span.map { $0.start <= date && date < $0.end } ?? false }
        let watched = source.watched.filter { inYear($0.watchedAt) }
        let shows = ranked(watched) { $0.runtimeMinutes ?? 0 }
        return YearRecap(
            year: year,
            finished: finished(source, inYear: inYear),
            ratings: ratings(source, inYear: inYear),
            topShows: Array(shows.prefix(RecapConstants.topShowCount)),
            showsWatched: shows.count,
            episodesByMonth: byMonth(watched, calendar: calendar) { _ in 1 },
            minutesByMonth: byMonth(watched, calendar: calendar) { $0.runtimeMinutes ?? 0 },
            rewatches: ranked(source.rewatches.filter { inYear($0.rewatchedAt) }) { _ in 0 }
        )
    }

    /// One rating per show rated in the year, as Profile counts them: a show's own stars, or its seasons' average until it has some.
    private static func ratings(_ source: RecapSource, inYear: (Date) -> Bool) -> [ShowRating] {
        let rated = RatedShows(
            ratings: source.ratings.filter { inYear($0.ratedAt) },
            seasons: source.seasonRatings.filter { inYear($0.ratedAt) }
        )
        return rated.rows.sorted { ($0.rating, $0.ratedAt) > ($1.rating, $1.ratedAt) }
    }

    private static func finished(_ source: RecapSource, inYear: (Date) -> Bool) -> [ShowActivity] {
        ShowActivitySummary.summarize(ratings: source.ratings, summaries: source.summaries)
            .compactMap { show -> (show: ShowActivity, at: Date)? in
                guard let date = show.finishedAt, !show.finishedAtUnknown, inYear(date) else { return nil }
                return (show, date)
            }
            .sorted { $0.at > $1.at }
            .map(\.show)
    }

    /// Shows by the time they took, as Watch Time ranks them, then by how often they appear and by name.
    private static func ranked<Row: ShowNamedRow>(_ rows: [Row], minutes: (Row) -> Int) -> [RecapShow] {
        Dictionary(grouping: rows, by: \.showID)
            .compactMap { id, rows in
                rows.first.map { row in
                    RecapShow(
                        id: id,
                        name: row.showName,
                        posterPath: row.showPosterPath,
                        count: rows.count,
                        minutes: rows.reduce(0) { $0 + minutes($1) }
                    )
                }
            }
            .sorted { lhs, rhs in
                let (left, right) = ((lhs.minutes, lhs.count), (rhs.minutes, rhs.count))
                guard left == right else { return left > right }
                return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
            }
    }

    private static func byMonth(_ watched: [EpisodeWatched], calendar: Calendar, adding amount: (EpisodeWatched) -> Int) -> [Int] {
        var totals = Array(repeating: 0, count: DataLimits.monthsPerYear)
        for row in watched {
            totals[calendar.component(.month, from: row.watchedAt) - 1] += amount(row)
        }
        return totals
    }
}
