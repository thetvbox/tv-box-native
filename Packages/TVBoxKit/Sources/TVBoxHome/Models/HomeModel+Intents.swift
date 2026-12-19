import Foundation
import TVBoxData
import TVBoxIntents

/// What Siri, Shortcuts, Spotlight, and the widgets read from Home and do through it.
extension HomeModel {
    /// The episodes out and waiting, reading the library and its seasons first when Home hasn't yet.
    public func waitingEpisodes() async -> [WaitingEpisode] {
        await load()
        await enrich()
        return episodesWaiting
    }

    /// The episodes out and waiting as Home stands now, for the widgets.
    public var episodesWaiting: [WaitingEpisode] {
        cards.compactMap(WaitingEpisode.init(card:))
    }

    /// Every show the member has watched, rated, started, set aside, or saved, each once.
    public var trackedShows: [ShowEntity] {
        let activity = ShowActivitySummary.summarize(
            ratings: library.ratings.rows,
            summaries: library.watched.summaries,
            started: library.started.rows,
            dismissed: library.dismissed.rows,
            dropped: library.dropped.rows
        ).map { ShowEntity(id: $0.showID, name: $0.showName, posterPath: $0.showPosterPath) }
        let saved = library.watchlist.rows.map { ShowEntity(id: $0.showID, name: $0.showName, posterPath: $0.showPosterPath) }
        var seen = Set<Int>()
        return (activity + saved).filter { seen.insert($0.id).inserted }
    }

    /// Marks a show's waiting episode watched for Siri or a widget, saying what comes next, or why it couldn't.
    public func logNextEpisode(of show: ShowEntity) async throws -> MarkedEpisode {
        _ = await waitingEpisodes()
        guard let card = cards.first(where: { $0.id == show.id }), let episode = card.readyEpisode else {
            throw WatchNextError.nothingWaiting(showName: show.name)
        }
        guard await markNextWatched(showID: show.id) else { throw WatchNextError.saveFailed(message: saveError ?? "") }
        return marked(card.name, season: episode.seasonNumber, number: episode.episodeNumber, showID: show.id)
    }

    /// Marks one episode of a show watched by its season and number, reading the show's seasons from TMDB.
    public func logEpisode(of show: ShowEntity, season: Int, number: Int) async throws -> MarkedEpisode {
        await load()
        let detail: TmdbShowDetail
        let episode: TmdbEpisode?
        do {
            detail = try await services.catalog.showDetail(id: show.id)
            episode = try await services.catalog.seasonDetail(showID: show.id, seasonNumber: season).episodes
                .first { $0.episodeNumber == number }
        } catch DataError.notFound {
            throw WatchNextError.noSuchEpisode(showName: show.name, season: season, number: number)
        } catch {
            throw WatchNextError.saveFailed(message: DataError.message(for: error))
        }
        guard let episode else { throw WatchNextError.noSuchEpisode(showName: detail.name, season: season, number: number) }
        let saved = await library.watched.mark(
            show: detail.ref,
            totalEpisodes: detail.numberOfEpisodes,
            episodes: [EpisodeInfo(episode)],
            at: WatchDate.now.day(now: services.now())
        )
        guard saved else { throw WatchNextError.saveFailed(message: library.watched.errorMessage ?? DataError.unknownFailure) }
        await library.resumeWatching(showID: show.id)
        await enrich()
        return marked(detail.name, season: season, number: number, showID: show.id)
    }

    /// Any show on TMDB by its id, tracked or not, for a show Siri saw on screen or Visual Intelligence found.
    public func showEntity(id: Int) async -> ShowEntity? {
        if let tracked = trackedShows.first(where: { $0.id == id }) { return tracked }
        guard let detail = try? await services.catalog.showDetail(id: id) else { return nil }
        return ShowEntity(id: detail.id, name: detail.name, posterPath: detail.posterPath)
    }

    /// Saves a show to the watchlist for Siri; false when it was there already.
    public func addToWatchlist(_ show: ShowEntity) async throws -> Bool {
        await load()
        guard !library.watchlist.contains(showID: show.id) else { return false }
        let ref = ShowRef(id: show.id, name: show.name, posterPath: show.posterPath)
        guard await library.watchlist.save(WatchlistItem.draft(userID: library.userID, show: ref, at: services.now())) else {
            throw WatchNextError.saveFailed(message: library.watchlist.errorMessage ?? DataError.unknownFailure)
        }
        return true
    }

    private func marked(_ name: String, season: Int, number: Int, showID: Int) -> MarkedEpisode {
        let next = cards.first { $0.id == showID }.flatMap(WaitingEpisode.init(card:))
        return MarkedEpisode(showName: name, season: season, number: number, next: next)
    }
}

extension WaitingEpisode {
    /// The card's waiting episode, once its seasons have loaded; nil while nothing is out.
    init?(card: UpNextCard) {
        guard let episode = card.readyEpisode else { return nil }
        self.init(
            showID: card.id,
            showName: card.name,
            posterPath: card.posterPath,
            season: episode.seasonNumber,
            number: episode.episodeNumber,
            title: episode.name,
            isNew: card.hasNewEpisode,
            watched: card.activity.watchedCount,
            total: card.activity.totalEpisodes ?? 0
        )
    }
}
