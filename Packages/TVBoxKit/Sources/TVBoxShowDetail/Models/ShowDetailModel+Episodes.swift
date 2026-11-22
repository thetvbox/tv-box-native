import Foundation
import TVBoxData

extension ShowDetailModel {
    /// Marks an episode watched now, or unmarks it with an undo, since unmarking forgets the day it was watched.
    public func toggleWatched(_ episode: TmdbEpisode) async {
        if watchedKeys.contains(episode.key) {
            let message = String(localized: "Unmarked S\(episode.seasonNumber), E\(episode.episodeNumber)", bundle: .module)
            await unmark([episode.key], undoMessage: message)
        } else {
            await mark([episode], on: .now, undoMessage: nil)
        }
    }

    /// Marks one episode watched on a chosen day, or with the day unknown.
    public func markWatched(_ episode: TmdbEpisode, on date: WatchDate) async {
        await mark([episode], on: date, undoMessage: nil)
    }

    /// The next episode to watch: the first aired, unwatched one of the season in progress, once that season has loaded.
    public var nextUp: TmdbEpisode? {
        guard !tracking.isFinished, let season = progress?.currentSeasonNumber, let detail = seasonDetails[season] else { return nil }
        let watched = watchedKeys
        return detail.episodes.first { !watched.contains($0.key) && hasAired($0) }
    }

    /// Shows the season holding the next episode and says which it is, so the page can scroll to it.
    public func goToNextUp() async -> EpisodeKey? {
        guard let episode = nextUp else { return nil }
        if selectedSeason != episode.seasonNumber { await selectSeason(episode.seasonNumber) }
        return episode.key
    }

    /// Marks every aired, unwatched episode of the episode's season up to and including it.
    public func markWatchedUpTo(_ episode: TmdbEpisode) async {
        await markNew(unwatchedUpTo(episode), on: .now)
    }

    /// True when marking up to this episode would mark anything, so the action only shows when it does something.
    public func canMarkWatchedUpTo(_ episode: TmdbEpisode) -> Bool {
        !unwatchedUpTo(episode).isEmpty
    }

    /// Marks every aired episode of the selected season watched, keeping the days already noted for watched ones.
    public func markSeasonWatched(on date: WatchDate) async {
        await markNew(airedForBulk(selectedSeasonDetail?.episodes ?? []), on: date)
    }

    /// Unmarks every watched episode of the selected season.
    public func unmarkSeason() async {
        guard let selectedSeason else { return }
        let keys = watchedKeys.filter { $0.season == selectedSeason }
        await unmark(Array(keys), undoMessage: String(localized: "Unmarked \(keys.count) episodes", bundle: .module))
    }

    /// Marks every aired episode of every season watched.
    public func markAllWatched(on date: WatchDate) async {
        guard !isMarkingAll else { return }
        isMarkingAll = true
        defer { isMarkingAll = false }
        let numbers = realSeasons.map(\.seasonNumber)
        do {
            let seasons = try await loadSeasons(numbers)
            await markNew(airedForBulk(seasons.flatMap(\.episodes)), on: date)
        } catch {
            errorMessage = String(localized: "Couldn't load every season's episodes. Try again.", bundle: .module)
        }
    }

    /// What a bulk mark covers: an undated episode counts only once something after it aired, as TMDB lists unaired ones undated.
    func airedForBulk(_ episodes: [TmdbEpisode]) -> [TmdbEpisode] {
        let ordered = episodes.sorted { ($0.seasonNumber, $0.episodeNumber) < ($1.seasonNumber, $1.episodeNumber) }
        guard ordered.contains(where: { airDate(of: $0) != nil }) else { return ordered }
        let lastAired = ordered.lastIndex { airDate(of: $0) != nil && hasAired($0) }
        return ordered.indices.filter { index in
            let episode = ordered[index]
            guard airDate(of: episode) == nil else { return hasAired(episode) }
            return lastAired.map { index < $0 } == true || laterSeasonHasAired(after: episode.seasonNumber)
        }
        .map { ordered[$0] }
    }

    private func laterSeasonHasAired(after season: Int) -> Bool {
        realSeasons.contains { summary in
            guard summary.seasonNumber > season, let airDate = summary.airDate else { return false }
            return !AirDates.isFuture(airDate, now: services.now())
        }
    }

    /// The seasons' episodes, reading the ones not loaded yet side by side, in the order asked.
    func loadSeasons(_ numbers: [Int]) async throws -> [TmdbSeasonDetail] {
        let missing = numbers.filter { seasonDetails[$0] == nil }
        let catalog = services.catalog
        let showID = showID
        try await withThrowingTaskGroup(of: (Int, TmdbSeasonDetail).self) { group in
            for number in missing {
                group.addTask { (number, try await catalog.seasonDetail(showID: showID, seasonNumber: number)) }
            }
            for try await (number, detail) in group {
                seasonDetails[number] = detail
            }
        }
        return numbers.compactMap { seasonDetails[$0] }
    }

    private func unwatchedUpTo(_ episode: TmdbEpisode) -> [TmdbEpisode] {
        let watched = watchedKeys
        return (seasonDetails[episode.seasonNumber]?.episodes ?? [])
            .filter { $0.episodeNumber <= episode.episodeNumber && !watched.contains($0.key) && hasAired($0) }
    }

    /// Marks the aired episodes not yet watched, leaving watched ones and their days alone; nothing new to mark does nothing.
    private func markNew(_ aired: [TmdbEpisode], on date: WatchDate) async {
        let watched = watchedKeys
        let fresh = aired.filter { !watched.contains($0.key) }
        guard aired.isEmpty || !fresh.isEmpty else { return }
        await mark(fresh, on: date, undoMessage: String(localized: "Marked \(fresh.count) episodes watched", bundle: .module))
    }

    private func mark(_ episodes: [TmdbEpisode], on date: WatchDate, undoMessage: String?) async {
        guard let show else { return }
        guard !episodes.isEmpty else {
            errorMessage = String(localized: "Nothing's aired yet, so there's nothing to mark watched.", bundle: .module)
            return
        }
        let infos = episodes.map(EpisodeInfo.init)
        let succeeded = await library.watched.mark(
            show: show.ref,
            totalEpisodes: show.numberOfEpisodes,
            episodes: infos,
            at: date.day(now: services.now()),
            dateUnknown: date == .unknown,
            undoMessage: undoMessage
        )
        guard report(succeeded, library.watched.errorMessage) else { return }
        savedMarks += 1
        await library.resumeWatching(showID: showID, joiningUndo: undoMessage == nil ? nil : library.undo.current?.id)
    }

    private func unmark(_ keys: [EpisodeKey], undoMessage: String?) async {
        report(await library.watched.unmark(showID: showID, keys: keys, undoMessage: undoMessage), library.watched.errorMessage)
    }
}
