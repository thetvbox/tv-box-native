import Foundation

/// Merges one user's watched episodes, rewatches, and ratings into a reverse-chronological diary.
public nonisolated enum DiaryBuilder {
    public static func entries(
        ratings: [ShowRating],
        watched: [EpisodeWatched],
        rewatches: [ShowRewatch],
        calendar: Calendar = .current
    ) -> [DiaryEntry] {
        var entries: [DatedEntry] = []
        var mergeTargets: [DayKey: Int] = [:]

        for (key, rows) in watchedGroups(watched, calendar: calendar) {
            entries.append(watchedEntry(rows, on: key))
            mergeTargets[key] = entries.count - 1
        }
        for rewatch in rewatches {
            entries.append(rewatchEntry(rewatch))
            let key = DayKey(showID: rewatch.showID, day: calendar.startOfDay(for: rewatch.rewatchedAt))
            if mergeTargets[key] == nil { mergeTargets[key] = entries.count - 1 }
        }
        for rating in ratings {
            let key = DayKey(showID: rating.showID, day: calendar.startOfDay(for: rating.ratedAt))
            if let target = mergeTargets[key] {
                entries[target].entry.rating = rating.rating
            } else {
                entries.append(ratedEntry(rating))
            }
        }
        return entries.sorted { $0.at > $1.at }.map(\.entry)
    }

    /// Entries for watched episodes with no real date, newest-added first, then by name.
    public static func undatedEntries(_ summaries: [UndatedShowWatchSummary]) -> [DiaryEntry] {
        summaries
            .sorted { $0.addedAt != $1.addedAt ? $0.addedAt > $1.addedAt : $0.showName.localizedCompare($1.showName) == .orderedAscending }
            .map { summary in
                DiaryEntry(
                    id: "watched-undated-\(summary.showID)",
                    kind: .watched,
                    show: ShowRef(id: summary.showID, name: summary.showName, posterPath: summary.showPosterPath),
                    at: nil,
                    episodeCount: summary.episodeCount,
                    episodes: undatedEpisodes(summary)
                )
            }
    }

    private static func undatedEpisodes(_ summary: UndatedShowWatchSummary) -> DiaryEpisodes {
        if summary.episodeCount > 1 { return seasonsSpan(summary.seasons) }
        guard let season = summary.soleSeasonNumber, let episode = summary.soleEpisodeNumber else { return .none }
        return .single(EpisodeKey(season: season, episode: episode), name: nil)
    }

    private static func watchedGroups(_ watched: [EpisodeWatched], calendar: Calendar) -> [(DayKey, [EpisodeWatched])] {
        var order: [DayKey] = []
        var groups: [DayKey: [EpisodeWatched]] = [:]
        var days = CalendarPeriods(of: .day, calendar: calendar)
        for row in watched where !row.watchedAtUnknown {
            let key = DayKey(showID: row.showID, day: days.start(for: row.watchedAt))
            if groups[key] == nil { order.append(key) }
            groups[key, default: []].append(row)
        }
        return order.compactMap { key in groups[key].map { (key, $0) } }
    }

    /// One show's episodes watched on one day, as a single entry.
    private static func watchedEntry(_ rows: [EpisodeWatched], on key: DayKey) -> DatedEntry {
        let latest = rows.reduce(rows[0]) { $1.watchedAt > $0.watchedAt ? $1 : $0 }
        return DatedEntry(
            at: latest.watchedAt,
            entry: DiaryEntry(
                id: "watched-\(key.showID)-\(Int(key.day.timeIntervalSince1970))",
                kind: .watched,
                show: ShowRef(id: latest.showID, name: latest.showName, posterPath: latest.showPosterPath),
                at: latest.watchedAt,
                episodeCount: rows.count,
                episodes: rows.count == 1 ? .single(latest.key, name: latest.episodeName) : multiEpisodes(rows)
            )
        )
    }

    /// A contiguous run, a short scattered list, or just the seasons involved.
    private static func multiEpisodes(_ rows: [EpisodeWatched]) -> DiaryEpisodes {
        let seasons = Set(rows.map(\.seasonNumber))
        guard seasons.count == 1, let season = seasons.first else { return seasonsSpan(Array(seasons)) }
        let numbers = Set(rows.map(\.episodeNumber)).sorted()
        let first = numbers.reduce(rows[0].episodeNumber, min)
        let last = numbers.reduce(rows[0].episodeNumber, max)
        if last - first + 1 == numbers.count { return .range(season: season, first: first, last: last) }
        return numbers.count <= DataLimits.scatteredEpisodeListing ? .scattered(season: season, episodes: numbers) : seasonsSpan([season])
    }

    private static func seasonsSpan(_ seasons: [Int]) -> DiaryEpisodes {
        let sorted = Set(seasons).sorted()
        guard let first = sorted.first, let last = sorted.last else { return .none }
        return .seasons(first: first, last: last)
    }

    private static func rewatchEntry(_ rewatch: ShowRewatch) -> DatedEntry {
        DatedEntry(
            at: rewatch.rewatchedAt,
            entry: DiaryEntry(
                id: "rewatched-\(rewatch.id.uuidString)",
                kind: .rewatched,
                show: ShowRef(id: rewatch.showID, name: rewatch.showName, posterPath: rewatch.showPosterPath),
                at: rewatch.rewatchedAt
            )
        )
    }

    private static func ratedEntry(_ rating: ShowRating) -> DatedEntry {
        DatedEntry(
            at: rating.ratedAt,
            entry: DiaryEntry(
                id: "rated-\(rating.id.uuidString)",
                kind: .rated,
                show: ShowRef(id: rating.showID, name: rating.showName, posterPath: rating.showPosterPath),
                at: rating.ratedAt,
                rating: rating.rating
            )
        )
    }
}

/// An entry paired with the date it sorts by, which every dated entry has.
private nonisolated struct DatedEntry {
    let at: Date
    var entry: DiaryEntry
}

/// One show on one day, the unit the diary merges watches, rewatches, and ratings by.
private nonisolated struct DayKey: Hashable, Sendable {
    let showID: Int
    let day: Date
}
