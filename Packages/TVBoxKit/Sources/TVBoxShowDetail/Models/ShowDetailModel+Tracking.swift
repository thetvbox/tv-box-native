import Foundation
import TVBoxCore
import TVBoxData

extension ShowDetailModel {
    /// Puts the show in Continue Watching from its first episode, with an undo.
    public func startWatching() async {
        guard let show, isAllowed(.start) else { return }
        let started = await library.startWatching(show.ref, totalEpisodes: show.numberOfEpisodes, at: services.now())
        confirm(report(started, library.started.errorMessage))
    }

    /// Hides a show under way from Continue Watching with an undo, or puts it back.
    public func toggleNowWatching() async {
        if tracking.isNowWatching {
            let hidden = ShowDismissed.draft(userID: user.id, showID: showID, at: services.now())
            let message = String(localized: "Removed from Continue Watching", bundle: .module)
            confirm(report(await library.dismissed.save(hidden, undoMessage: message), library.dismissed.errorMessage))
        } else {
            confirm(report(await library.dismissed.remove(showID: showID), library.dismissed.errorMessage))
        }
    }

    /// Adds the show to the watchlist, or takes it off with an undo.
    public func toggleWatchlist() async {
        guard let show, isAllowed(.save) else { return }
        if isOnWatchlist {
            let message = String(localized: "Removed from Watchlist", bundle: .module)
            confirm(report(await library.watchlist.remove(showID: showID, undoMessage: message), library.watchlist.errorMessage))
        } else {
            let item = WatchlistItem.draft(userID: user.id, show: show.ref, at: services.now())
            confirm(report(await library.watchlist.save(item), library.watchlist.errorMessage))
        }
    }

    private func confirm(_ succeeded: Bool) {
        if succeeded { savedToggles += 1 }
    }

    /// Drops the show with an undo, or picks it back up.
    public func toggleDropped() async {
        guard let show else { return }
        if tracking.isDropped {
            report(await library.dropped.remove(showID: showID), library.dropped.errorMessage)
        } else {
            let dropped = ShowDropped.draft(userID: user.id, show: show.ref, at: services.now())
            let message = String(localized: "Dropped \(show.name)", bundle: .module)
            report(await library.dropped.save(dropped, undoMessage: message), library.dropped.errorMessage)
        }
    }

    /// Shows a failed change's message, if the change failed, and says whether it succeeded.
    @discardableResult
    func report(_ succeeded: Bool, _ message: String?) -> Bool {
        guard !succeeded else { return true }
        errorMessage = message ?? DataError.unsavedChange
        return false
    }
}
