import Foundation
import os
import TVBoxData

extension HomeModel {
    /// Fetches what the cards still need, one read after another, so two asked for at once never ask the services twice.
    public func enrich() async {
        await enrich(rereading: .nothing)
    }

    /// Reads the title art of the shows in progress ahead of time, so a show's page has it from its first frame.
    public func readTitleLogos() async -> [TmdbLogo] {
        let catalog = services.catalog
        let logos = await boundedResults(for: nowWatching.map(\.showID)) { await catalog.titleLogo(showID: $0) }
        return Array(logos.values)
    }

    /// Reads the scores and ratings of the shows in progress and the latest saved ones, so their pages open with them.
    public func readScoresAhead() async {
        let saved = library.watchlist.rows.prefix(HomeConstants.savedShowsReadAhead).map(\.showID)
        let ids = nowWatching.map(\.showID) + saved
        async let ratings: Void = services.groupRatings.readAhead(showIDs: ids)
        let details = readings.details
        await services.scores.readAhead(nowWatching.compactMap { details[$0.showID] })
        await services.scores.readAhead(Array(await services.catalog.showDetails(ids: saved).values))
        await ratings
    }

    /// Fetches what the cards still need, and reads again what `known` holds.
    func enrich(rereading known: HomeReread) async {
        let previous = enriching
        let task = Task {
            await previous?.value
            await readWhatCardsNeed(rereading: known)
        }
        enriching = task
        await task.value
    }

    /// The shows in progress first, then any finished one coming back, and last where the episodes on their way come out.
    private func readWhatCardsNeed(rereading known: HomeReread) async {
        let inProgress = nowWatching.map(\.showID)
        await read(inProgress, rereading: known)
        await loadProviders(ofSeasons: content.currentSeasons.filter { (readings.details[$0.showID]?.trackedSeasons.count ?? 0) > 1 })
        // A read before any show has arrived places nothing, so it doesn't count.
        if !inProgress.isEmpty { hasEnriched = true }
        await findReturningShows()
        await read(Array(readings.returning), rereading: known)
        await loadProviders(ofSeasons: Set(content.sections.upcoming.map {
            SeasonKey(showID: $0.showID, season: $0.episode.seasonNumber)
        }))
    }

    /// Looks through the finished shows not yet looked at for a new season with a date; most have none, so nothing more is read.
    private func findReturningShows() async {
        let unread = activity.recentlyFinished.map(\.showID).filter { !readings.finishedRead.contains($0) }
        guard !unread.isEmpty else { return }
        let details = await services.catalog.showDetails(ids: unread)
        let returning = details.filter { !$0.value.airingSeasons(now: services.now(), calendar: services.calendar).isEmpty }
        var updated = readings
        updated.finishedRead.formUnion(details.keys)
        updated.returning = updated.returning.subtracting(details.keys).union(returning.keys)
        updated.details.merge(returning) { _, new in new }
        readings = updated
    }

    /// Asks where these seasons stream, one of a show at a time, leaving out any already asked about.
    private func loadProviders(ofSeasons wanted: Set<SeasonKey>) async {
        let seasons = wanted.subtracting(readings.resolvedSeasons)
        guard !seasons.isEmpty else { return }
        let asked = Dictionary(seasons.map { ($0.showID, $0.season) }) { first, _ in first }
        let found = await services.streaming.seasonPlatforms(for: asked, region: services.region)
        var updated = readings
        for key in seasons { updated.seasonProviders[key] = found[key.showID] }
        updated.resolvedSeasons.formUnion(seasons)
        readings = updated
    }

    /// Shows, the member's episodes, and streaming are read together, then the corrected dates and each current season.
    private func read(_ ids: [Int], rereading known: HomeReread) async {
        guard !ids.isEmpty else { return }
        let readable = ids.filter { !readings.failedShows.contains($0) }
        let unread = readable.filter { known.episodes.contains($0) || !library.watched.isLoaded(showID: $0) }
        let unresolved = ids.filter { !readings.resolvedProviders.contains($0) }
        async let episodes: Void = library.watched.load(showIDs: unread)
        async let streaming: Void = loadProviders(unresolved)
        await loadShows(readable.filter { known.shows.contains($0) || readings.details[$0] == nil })
        // A refresh reads the corrections again in place, so cards keep their dates until the new ones arrive.
        let uncorrected = ids.filter { known.schedules.contains($0) || readings.schedules[$0] == nil }
        let correctable = uncorrected.compactMap { readings.details[$0] }
        async let schedules = schedules(of: correctable)
        await episodes
        let unreadable = unread.filter { library.watched.phase(forShow: $0) == .failed }
        if !unreadable.isEmpty { readings.failedShows.formUnion(unreadable) }
        let fresh = await currentSeasons(content.neededSeasons.filter { known.seasons.contains($0) || readings.seasons[$0] == nil })
        await place(seasons: fresh, schedules: schedules)
        await streaming
    }

    private func loadShows(_ ids: [Int]) async {
        guard !ids.isEmpty else { return }
        let loaded = await services.catalog.showDetails(ids: ids)
        var updated = readings
        updated.details.merge(loaded) { _, new in new }
        updated.failedShows.formUnion(ids.filter { updated.details[$0] == nil })
        readings = updated
    }

    private func schedules(of shows: [TmdbShowDetail]) async -> [Int: EpisodeSchedule] {
        let imdbIDs = Dictionary(shows.map { ($0.id, $0.externalIDs?.imdbID) }) { first, _ in first }
        let tvmaze = services.tvmaze
        return await boundedResults(for: Array(imdbIDs.keys)) { await tvmaze.schedule(imdbID: imdbIDs[$0] ?? nil) }
    }

    private func loadProviders(_ ids: [Int]) async {
        guard !ids.isEmpty else { return }
        let found = await services.streaming.platforms(for: ids, region: services.region)
        var updated = readings
        updated.providers.merge(found) { _, new in new }
        updated.resolvedProviders.formUnion(ids)
        readings = updated
    }

    /// The seasons that could be read; a show whose season never arrived says so on its card.
    private func currentSeasons(_ keys: Set<SeasonKey>) async -> [SeasonKey: TmdbSeasonDetail] {
        let (catalog, logger) = (services.catalog, logger)
        let loaded = await boundedResults(for: Array(keys)) { key in
            do {
                return try await catalog.seasonDetail(showID: key.showID, seasonNumber: key.season)
            } catch {
                logger.error("A season failed to load: \(error.localizedDescription, privacy: .public)")
                return nil
            }
        }
        // A card can do without a season further on, so only the one the member is in counts.
        let missing = keys.intersection(content.currentSeasons).filter { loaded[$0] == nil && readings.seasons[$0] == nil }
        if !missing.isEmpty { readings.failedShows.formUnion(missing.map(\.showID)) }
        return loaded
    }

    /// Puts seasons and corrected dates in place together, so an episode never shows one date and then another.
    private func place(seasons: [SeasonKey: TmdbSeasonDetail], schedules: [Int: EpisodeSchedule]) {
        guard !seasons.isEmpty || !schedules.isEmpty else { return }
        var updated = readings
        updated.seasons.merge(seasons) { _, new in new }
        updated.schedules.merge(schedules) { _, new in new }
        updated.correctDates(of: Set(seasons.keys.map(\.showID)).union(schedules.keys), calendar: services.calendar)
        readings = updated
    }
}
