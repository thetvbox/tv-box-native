import Foundation
import os
import TVBoxData

extension HomeModel {
    /// Fetches what the cards still need: shows, the member's episodes, air dates, and streaming, then each current season.
    public func enrich(rereadingSeasons: Bool = false) async {
        let ids = nowWatching.map(\.showID)
        await loadShows(ids.filter { details[$0] == nil && !failedShows.contains($0) })
        let unloaded = ids.filter { !library.watched.isLoaded(showID: $0) && !failedShows.contains($0) }
        // A refresh reads the corrections again in place, so cards keep their dates until the new ones arrive.
        let uncorrected = ids.compactMap { id in rereadingSeasons || corrections[id] == nil ? details[id] : nil }
        let unresolved = ids.filter { !resolvedProviders.contains($0) }
        await withDiscardingTaskGroup { group in
            for id in unloaded { group.addTask { await self.library.watched.load(showID: id) } }
            for show in uncorrected { group.addTask { await self.loadCorrections(of: show) } }
            if !unresolved.isEmpty { group.addTask { await self.loadProviders(unresolved) } }
        }
        guard !Task.isCancelled else { return }
        failedShows.formUnion(unloaded.filter { library.watched.phase(forShow: $0) == .failed })
        await loadSeasons(neededSeasons.filter { rereadingSeasons || seasons[$0] == nil })
        // A read before any show has arrived places nothing, so it doesn't count.
        if !ids.isEmpty { hasEnriched = true }
    }

    private func loadShows(_ ids: [Int]) async {
        guard !ids.isEmpty else { return }
        let loaded = await services.catalog.showDetails(ids: ids)
        details.merge(loaded) { _, new in new }
        guard !Task.isCancelled else { return }
        failedShows.formUnion(ids.filter { loaded[$0] == nil })
    }

    private func loadCorrections(of show: TmdbShowDetail) async {
        corrections[show.id] = await services.tvmaze.correctedAirDates(imdbID: show.externalIDs?.imdbID)
    }

    private func loadProviders(_ ids: [Int]) async {
        let found = await services.streaming.platforms(for: ids, region: services.region)
        providers.merge(found) { _, new in new }
        guard !Task.isCancelled else { return }
        resolvedProviders.formUnion(ids)
    }

    private func loadSeasons(_ keys: Set<SeasonKey>) async {
        await withDiscardingTaskGroup { group in
            for key in keys { group.addTask { await self.loadSeason(key) } }
        }
    }

    private func loadSeason(_ key: SeasonKey) async {
        do {
            seasons[key] = try await services.catalog.seasonDetail(showID: key.showID, seasonNumber: key.season)
        } catch {
            guard seasons[key] == nil, !DataError.isCancellation(error), !Task.isCancelled else { return }
            failedShows.insert(key.showID)
            logger.error("A season failed to load: \(error.localizedDescription, privacy: .public)")
        }
    }
}
