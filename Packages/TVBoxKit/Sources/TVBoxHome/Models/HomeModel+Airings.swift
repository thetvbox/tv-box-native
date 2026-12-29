import Foundation
import TVBoxData

/// What Home knows of the episodes to come, compared to tell when there's something new to schedule.
public nonisolated struct HomeAirings: Equatable, Sendable {
    /// Episodes still to come of the shows in progress, most recently watched show first.
    public let inProgress: [AiringEpisode]
    /// The shows watched to the end, most recently finished first, any of which may come back.
    let finished: [Int]
}

extension HomeModel {
    /// The episodes to come as Home stands now, or nil until it can tell, so a launch without a connection clears nothing.
    public var airings: HomeAirings? {
        guard phase == .loaded, nowWatching.isEmpty || hasEnriched else { return nil }
        guard cards.isEmpty || cards.contains(where: { !$0.failedToLoad }) else { return nil }
        let finished = activity.shows
            .filter { $0.finished && !$0.dropped && !$0.dismissed }
            .sorted { ($0.finishedAt ?? .distantPast) > ($1.finishedAt ?? .distantPast) }
            .prefix(HomeConstants.finishedShowsWatchedFor)
            .map(\.showID)
        return HomeAirings(inProgress: content.airings, finished: finished)
    }

    /// Those episodes and any of finished shows coming back, or nil when the finished shows can't be read.
    public func allAirings(_ airings: HomeAirings) async -> [AiringEpisode]? {
        guard !airings.finished.isEmpty else { return airings.inProgress }
        let read = await services.catalog.readDetails(ids: airings.finished)
        guard !read.details.isEmpty || read.failed.isEmpty else { return nil }
        let found = await boundedResults(for: airings.finished) { id -> [AiringEpisode]? in
            guard let show = read.details[id] else { return nil }
            return await self.airings(ofFinished: show)
        }
        return airings.inProgress + airings.finished.flatMap { found[$0] ?? [] }
    }

    /// What's coming of a finished show, from the seasons TMDB says are about to air; most have none, so nothing more is read.
    private func airings(ofFinished show: TmdbShowDetail) async -> [AiringEpisode]? {
        let seasons = show.airingSeasons(now: services.now(), calendar: services.calendar).sorted()
        guard !seasons.isEmpty else { return nil }
        let schedule = await services.tvmaze.schedule(imdbID: show.externalIDs?.imdbID)
        var airings: [AiringEpisode] = []
        for number in seasons {
            guard let season = try? await services.catalog.seasonDetail(showID: show.id, seasonNumber: number) else { continue }
            let days = schedule.days(for: season.episodes, calendar: services.calendar)
            airings += self.airings(in: season, of: show.id, corrected: days).map { AiringEpisode(show: show.ref, airing: $0) }
        }
        return airings
    }

    /// The next episode to air of a show with none waiting, or one airing soon further on than the one waiting.
    func upcomingEpisode(of card: UpNextCard, among airings: [UpcomingAiring]) -> UpcomingEpisode? {
        guard card.status != nil else { return nil }
        let waiting = card.readyEpisode?.key
        let today = services.calendar.startOfDay(for: services.now())
        let horizon = services.calendar.date(byAdding: .day, value: HomeConstants.airingSoonDays, to: today) ?? today
        let first = airings.first { airing in waiting.map { airing.episode.key != $0 && airing.day <= horizon } ?? true }
        return first.flatMap { upcoming($0, of: card, among: airings) }
    }

    /// The episode with what it is to its season, any more out the same day, and what the member has to watch before it.
    private func upcoming(_ first: UpcomingAiring, of card: UpNextCard, among airings: [UpcomingAiring]) -> UpcomingEpisode? {
        let key = first.episode.key
        guard let season = readings.seasons[SeasonKey(showID: card.id, season: key.season)] else { return nil }
        let sameDay = airings.filter { $0.day == first.day && $0.episode.seasonNumber == key.season }
        let last = sameDay.map(\.episode.episodeNumber).max() ?? key.episode
        let earlierSeasons = (card.progress?.segments ?? [])
            .filter { $0.seasonNumber < key.season }
            .reduce(0) { $0 + $1.total - $1.watched }
        let earlierEpisodes = UpNext.unwatchedCount(
            before: first,
            in: season,
            watched: library.watched.watchedKeys(forShow: card.id),
            corrected: readings.corrections[card.id] ?? [:],
            calendar: services.calendar
        )
        return UpcomingEpisode(
            showID: card.id,
            showName: card.name,
            episode: first.episode,
            lastNumber: last,
            day: first.day,
            occasion: SeasonOccasion(first: key.episode, last: last, in: season),
            episodesBefore: earlierSeasons + earlierEpisodes
        )
    }

    /// The show's episodes airing today or later, soonest first, from the seasons read so far.
    func airings(of show: TmdbShowDetail?, in keys: Set<SeasonKey>) -> [UpcomingAiring] {
        guard let show else { return [] }
        return keys.compactMap { readings.seasons[$0] }
            .flatMap { airings(in: $0, of: show.id, corrected: readings.corrections[show.id] ?? [:]) }
            .sorted { ($0.day, $0.episode.key) < ($1.day, $1.episode.key) }
    }

    /// The season's episodes the member hasn't watched, airing today or later.
    func airings(in season: TmdbSeasonDetail, of showID: Int, corrected: [EpisodeKey: String]) -> [UpcomingAiring] {
        UpNext.airings(
            in: season,
            watched: library.watched.watchedKeys(forShow: showID),
            corrected: corrected,
            now: services.now(),
            calendar: services.calendar
        )
    }
}
