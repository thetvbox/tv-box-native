import Foundation
import TVBoxData

/// What Home knows of the episodes to come, compared to tell when there's something new to schedule.
public nonisolated struct HomeAirings: Equatable, Sendable {
    /// Episodes still to come of the shows in progress, most recently watched show first.
    public let inProgress: [AiringEpisode]
    /// The shows watched to the end, most recently finished first, any of which may come back.
    let finished: [FinishedShow]
}

/// A show watched to its last known episode, and how many that was.
nonisolated struct FinishedShow: Equatable, Sendable {
    let id: Int
    let watched: Int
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
            .map { FinishedShow(id: $0.showID, watched: $0.watchedCount) }
        return HomeAirings(inProgress: content.airings, finished: finished)
    }

    /// Those episodes and any of finished shows coming back, or nil when the finished shows can't be read.
    public func allAirings(_ airings: HomeAirings) async -> [AiringEpisode]? {
        guard !airings.finished.isEmpty else { return airings.inProgress }
        let read = await services.catalog.readDetails(ids: airings.finished.map(\.id))
        guard !read.details.isEmpty || read.failed.isEmpty else { return nil }
        let (now, calendar) = (services.now(), services.calendar)
        let returning = airings.finished.compactMap { finished in
            read.details[finished.id].flatMap { ReturningShow(detail: $0, watched: finished.watched, now: now, calendar: calendar) }
        }
        let found = await boundedResults(for: returning) { await self.airings(of: $0) }
        return airings.inProgress + returning.flatMap { found[$0] ?? [] }
    }

    private func airings(of returning: ReturningShow) async -> [AiringEpisode]? {
        async let corrected = services.tvmaze.correctedAirDates(imdbID: returning.imdbID)
        guard let season = try? await services.catalog.seasonDetail(showID: returning.show.id, seasonNumber: returning.season) else {
            return nil
        }
        return await episodes(of: returning.show, in: season, corrected: corrected)
    }

    /// The season's episodes still to come, today's among them.
    func episodes(of show: ShowRef, in season: TmdbSeasonDetail, corrected: [EpisodeKey: String]) -> [AiringEpisode] {
        UpNext.airings(
            in: season,
            watched: library.watched.watchedKeys(forShow: show.id),
            corrected: corrected,
            now: services.now(),
            calendar: services.calendar
        )
        .map { AiringEpisode(show: show, airing: $0) }
    }
}

/// A finished show with more on the way: a season with a date ahead, or episodes the member hasn't seen.
private nonisolated struct ReturningShow: Hashable, Sendable {
    let show: ShowRef
    let season: Int
    let imdbID: String?

    init?(detail: TmdbShowDetail, watched: Int, now: Date, calendar: Calendar) {
        guard let last = detail.trackedSeasons.last else { return nil }
        let starts = last.airDate.map { AirDates.isFuture($0, now: now, calendar: calendar) } ?? false
        guard starts || (detail.numberOfEpisodes ?? 0) > watched else { return nil }
        show = detail.ref
        season = last.seasonNumber
        imdbID = detail.externalIDs?.imdbID
    }
}
