import Foundation
import TVBoxData

extension HomeModel {
    /// Marks a show's waiting episode watched, with an undo, and moves its card on to the next; false if it couldn't.
    @discardableResult
    public func markNextWatched(showID: Int, on date: WatchDate = .now) async -> Bool {
        guard !marking.contains(showID) else { return true }
        guard let card = cards.first(where: { $0.id == showID }), let episode = card.readyEpisode, let show = card.show else {
            return false
        }
        marking.insert(showID)
        defer { marking.remove(showID) }
        let message = String(
            localized: "Marked \(show.name) S\(episode.seasonNumber) E\(episode.episodeNumber) watched",
            bundle: .module
        )
        let succeeded = await library.watched.mark(
            show: show.ref,
            totalEpisodes: show.numberOfEpisodes,
            episodes: [EpisodeInfo(episode)],
            at: date.day(now: services.now()),
            dateUnknown: date == .unknown,
            undoMessage: message
        )
        guard succeeded else {
            report(library.watched.errorMessage)
            return false
        }
        markedCount += 1
        await library.resumeWatching(showID: showID, joiningUndo: library.undo.current?.id)
        await enrich()
        return true
    }

    /// Takes a show out of Continue Watching until the member watches more of it, with an undo.
    public func hide(showID: Int) async {
        let hidden = ShowDismissed.draft(userID: library.userID, showID: showID, at: services.now())
        let message = String(localized: "Removed from Continue Watching", bundle: .module)
        guard await library.dismissed.save(hidden, undoMessage: message) else {
            report(library.dismissed.errorMessage)
            return
        }
    }

    /// Takes a show off the watchlist, with an undo.
    public func removeFromWatchlist(_ show: ShowRef) async {
        if !(await library.removeFromWatchlist(show)) { report(library.watchlist.errorMessage) }
    }

    /// Whether a saved show has yet to be started.
    public func canStart(_ show: ShowRef) -> Bool {
        library.canStart(showID: show.id)
    }

    /// Moves a saved show to Continue Watching with an undo, and reads its first episode for its card.
    public func startWatching(_ show: ShowRef) async {
        guard await library.startWatching(show, at: services.now()) else { return report(library.started.errorMessage) }
        await enrich()
    }

    private func report(_ message: String?) {
        saveError = message ?? DataError.unsavedChange
    }
}
