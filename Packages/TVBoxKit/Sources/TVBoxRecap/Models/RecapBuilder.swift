import Foundation
import TVBoxData

/// Works out which years have activity and what each one held.
public nonisolated enum RecapBuilder {
    /// Every year with a dated watch, rating, or rewatch, newest first.
    public static func years(in source: RecapSource, calendar: Calendar) -> [Int] {
        let dates = source.ratings.map(\.ratedAt) + source.watched.map(\.watchedAt) + source.rewatches.map(\.rewatchedAt)
        return Set(dates.map { calendar.component(.year, from: $0) }).sorted(by: >)
    }

    public static func recap(year: Int, from source: RecapSource, calendar: Calendar) -> YearRecap {
        let inYear: (Date) -> Bool = { calendar.component(.year, from: $0) == year }
        let watched = source.watched.filter { inYear($0.watchedAt) }
        let shows = ranked(watched)
        return YearRecap(
            year: year,
            finished: finished(source, inYear: inYear),
            ratings: source.ratings.filter { inYear($0.ratedAt) }.sorted { ($0.rating, $0.ratedAt) > ($1.rating, $1.ratedAt) },
            topShows: Array(shows.prefix(RecapConstants.topShowCount)),
            showsWatched: shows.count,
            episodesByMonth: episodesByMonth(watched, calendar: calendar),
            minutesWatched: watched.reduce(0) { $0 + ($1.runtimeMinutes ?? 0) },
            rewatches: ranked(source.rewatches.filter { inYear($0.rewatchedAt) })
        )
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

    /// Shows by how often they appear, the most first and by name within a count.
    private static func ranked<Row: ShowNamedRow>(_ rows: [Row]) -> [RecapShow] {
        Dictionary(grouping: rows, by: \.showID)
            .compactMap { id, rows in
                rows.first.map { RecapShow(id: id, name: $0.showName, posterPath: $0.showPosterPath, count: rows.count) }
            }
            .sorted { lhs, rhs in
                guard lhs.count == rhs.count else { return lhs.count > rhs.count }
                return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
            }
    }

    private static func episodesByMonth(_ watched: [EpisodeWatched], calendar: Calendar) -> [Int] {
        var counts = Array(repeating: 0, count: RecapConstants.monthsInYear)
        for row in watched {
            counts[calendar.component(.month, from: row.watchedAt) - 1] += 1
        }
        return counts
    }
}

/// A row that names the show it belongs to.
nonisolated protocol ShowNamedRow {
    var showID: Int { get }
    var showName: String { get }
    var showPosterPath: String? { get }
}

nonisolated extension EpisodeWatched: ShowNamedRow {}
nonisolated extension ShowRewatch: ShowNamedRow {}
