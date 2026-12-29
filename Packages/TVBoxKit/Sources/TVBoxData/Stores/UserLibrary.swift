import Foundation
import Supabase
import TVBoxCore

/// Where a member's library is read from and saved to.
public nonisolated struct LibraryBackends: Sendable {
    public let watched: any WatchedBackend
    public let ratings: any ShowRowBackend<ShowRating>
    public let watchlist: any ShowRowBackend<WatchlistItem>
    public let started: any ShowRowBackend<ShowStarted>
    public let dismissed: any ShowRowBackend<ShowDismissed>
    public let dropped: any ShowRowBackend<ShowDropped>
    public let rewatches: any RewatchBackend
    public let lists: any ListsBackend
    public let follows: any FollowsBackend
    public let seasonRatings: any SeasonRatingBackend

    public init(
        watched: any WatchedBackend,
        ratings: any ShowRowBackend<ShowRating>,
        watchlist: any ShowRowBackend<WatchlistItem>,
        started: any ShowRowBackend<ShowStarted>,
        dismissed: any ShowRowBackend<ShowDismissed>,
        dropped: any ShowRowBackend<ShowDropped>,
        rewatches: any RewatchBackend,
        lists: any ListsBackend,
        follows: any FollowsBackend,
        seasonRatings: any SeasonRatingBackend
    ) {
        self.watched = watched
        self.ratings = ratings
        self.watchlist = watchlist
        self.started = started
        self.dismissed = dismissed
        self.dropped = dropped
        self.rewatches = rewatches
        self.lists = lists
        self.follows = follows
        self.seasonRatings = seasonRatings
    }
}

/// A signed-in member's watches, ratings, statuses, rewatches, and lists, sharing one undo offer across every screen.
@MainActor
public final class UserLibrary {
    public let userID: UUID
    public let undo: UndoSlot
    public let watched: WatchedStore
    public let ratings: ShowRowStore<ShowRating>
    public let watchlist: ShowRowStore<WatchlistItem>
    public let started: ShowRowStore<ShowStarted>
    public let dismissed: ShowRowStore<ShowDismissed>
    public let dropped: ShowRowStore<ShowDropped>
    public let rewatches: RewatchStore
    public let lists: ListsStore
    public let follows: FollowStore
    public let seasonRatings: SeasonRatingStore
    /// Asks someone without an account for one, and holds what they tapped until their library is this one.
    public let gate: AccountGate?

    /// `isMine` is false for another member's library, which has no follow requests of its own to read.
    public init(
        userID: UUID, backends: LibraryBackends, isMine: Bool = true, gate: AccountGate? = nil, undo: UndoSlot = UndoSlot()
    ) {
        self.gate = gate
        self.userID = userID
        self.undo = undo
        watched = WatchedStore(backend: backends.watched, userID: userID, undo: undo)
        ratings = ShowRowStore(backend: backends.ratings, userID: userID, undo: undo)
        watchlist = ShowRowStore(backend: backends.watchlist, userID: userID, undo: undo)
        started = ShowRowStore(backend: backends.started, userID: userID, undo: undo)
        dismissed = ShowRowStore(backend: backends.dismissed, userID: userID, undo: undo)
        dropped = ShowRowStore(backend: backends.dropped, userID: userID, undo: undo)
        rewatches = RewatchStore(backend: backends.rewatches, userID: userID, undo: undo)
        lists = ListsStore(backend: backends.lists, userID: userID, undo: undo)
        follows = FollowStore(backend: backends.follows, userID: userID, readsRequests: isMine, undo: undo)
        seasonRatings = SeasonRatingStore(backend: backends.seasonRatings, userID: userID)
    }

    /// Whether this is the empty library of someone looking around without an account.
    public var isVisitors: Bool { userID == AppUser.visitor.id }

    private let reading = SharedRead()

    /// True once rows kept from a past launch fill the library, so screens can draw before the server answers.
    public private(set) var isRestored = false

    /// What the library has read, to keep for the next launch; the diary's rows are Profile's to add.
    public var snapshot: LibrarySnapshot {
        var kept = LibrarySnapshot()
        kept.ratings = ratings.rows
        kept.watchlist = watchlist.rows
        kept.started = started.rows
        kept.dismissed = dismissed.rows
        kept.dropped = dropped.rows
        kept.rewatches = rewatches.rewatches
        kept.summaries = watched.keptSummaries
        kept.lists = lists.lists
        kept.following = follows.following
        kept.followers = follows.followers
        kept.seasonRatings = seasonRatings.phase == .loaded ? seasonRatings.rows : nil
        return kept
    }

    /// Fills every store nothing has read yet from rows kept last time; each store's next read replaces them.
    public func restore(_ kept: LibrarySnapshot) {
        ratings.restore(kept.ratings)
        watchlist.restore(kept.watchlist)
        started.restore(kept.started)
        dismissed.restore(kept.dismissed)
        dropped.restore(kept.dropped)
        rewatches.restore(kept.rewatches)
        watched.restoreSummaries(kept.summaries)
        lists.restore(kept.lists)
        follows.restore(following: kept.following, followers: kept.followers)
        if let seasons = kept.seasonRatings { seasonRatings.restore(seasons) }
        isRestored = true
    }

    /// Loads every per-show status that hasn't loaded yet, all at once.
    public func loadStatuses() async {
        let loads = pendingStatusLoads()
        await withDiscardingTaskGroup { group in
            for load in loads { group.addTask { await load() } }
        }
    }

    /// Reads every per-show status, the watch totals, and the lists again, all at once; Home and Profile share it.
    public func refresh(_ reread: Reread) async {
        await reading.run(reread) { [self] in
            let loads = pendingStatusLoads(includingLoaded: true)
            await withDiscardingTaskGroup { group in
                for load in loads { group.addTask { await load() } }
                group.addTask { await self.watched.loadSummaries() }
                group.addTask { await self.lists.load() }
            }
            return statusError == nil && watched.summariesPhase == .loaded && lists.phase == .loaded
        }
    }

    /// Reads nothing more for a member who has signed out, whose pages are still fading away.
    public func close() {
        reading.close()
        follows.close()
    }

    public var isClosed: Bool { reading.isClosed }

    /// Whether something can be done to a show now; someone without an account is asked to sign in for it instead.
    public func allows(_ action: AccountAction, for show: ShowRef) -> Bool {
        guard isVisitors, let gate else { return true }
        gate.ask(action, for: show)
        return false
    }

    /// Saves a show to the watchlist.
    @discardableResult
    public func saveForLater(_ show: ShowRef, at date: Date = .now) async -> Bool {
        guard allows(.save, for: show) else { return false }
        return await watchlist.save(WatchlistItem.draft(userID: userID, show: show, at: date))
    }

    /// Takes a show off the watchlist, with an undo.
    @discardableResult
    public func removeFromWatchlist(_ show: ShowRef) async -> Bool {
        let message = String(localized: "Removed \(show.name) from Watchlist", bundle: .module)
        return await watchlist.remove(showID: show.id, undoMessage: message)
    }

    /// Saves a show for later, or takes it off again.
    public func toggleWatchlist(_ show: ShowRef) async {
        if watchlist.contains(showID: show.id) { await removeFromWatchlist(show) } else { await saveForLater(show) }
    }

    /// Whether there's a show here to start: none of it watched, and not in Continue Watching already.
    public func canStart(showID: Int) -> Bool {
        guard !watched.hasStarted(showID: showID) else { return false }
        return !started.contains(showID: showID) || dismissed.contains(showID: showID) || dropped.contains(showID: showID)
    }

    /// Puts a show in Continue Watching from its first episode, and off the watchlist, with an undo for both.
    @discardableResult
    public func startWatching(_ show: ShowRef, totalEpisodes: Int? = nil, at date: Date = .now) async -> Bool {
        guard allows(.start, for: show) else { return false }
        let row = ShowStarted.draft(userID: userID, show: show, totalEpisodes: totalEpisodes, at: date)
        let message = String(localized: "Added \(show.name) to Continue Watching", bundle: .module)
        guard await started.save(row, undoMessage: message) else { return false }
        await resumeWatching(showID: show.id, joiningUndo: undo.current?.id)
        return true
    }

    /// Puts several shows in Continue Watching, the first on top, with one undo for them all; returns the ones that didn't save.
    public func startWatching(_ shows: [ShowRef], at date: Date = .now) async -> [ShowRef] {
        if shows.count == 1 {
            let isStarted = await startWatching(shows[0], at: date)
            started.dismissError()
            return isStarted ? [] : shows
        }
        let places = Dictionary(shows.enumerated().map { ($1, TimeInterval(-$0)) }) { first, _ in first }
        let saved = await boundedResults(for: shows) { [started, userID] show in
            let row = ShowStarted.draft(userID: userID, show: show, totalEpisodes: nil, at: date.addingTimeInterval(places[show] ?? 0))
            return await started.save(row) ? true : nil
        }
        started.dismissError()
        offerUndo(ofStarting: shows.filter { saved[$0] == true })
        return shows.filter { saved[$0] == nil }
    }

    private func offerUndo(ofStarting shows: [ShowRef]) {
        guard !shows.isEmpty else { return }
        let message = AttributedString(localized: "Added ^[\(shows.count) show](inflect: true) to Continue Watching", bundle: .module)
        undo.offer(String(message.characters)) { [started] in
            for show in shows {
                guard await started.remove(showID: show.id) else { return started.errorMessage ?? DataError.unsavedChange }
            }
            return nil
        }
    }

    /// Why starting a show or saving one for later didn't work, for a page that offers both.
    public var shelfError: String? { started.errorMessage ?? watchlist.errorMessage }

    public func dismissShelfError() {
        started.dismissError()
        watchlist.dismissError()
    }

    /// New progress puts a show back in Continue Watching, off the watchlist and dropped; undoing the mark `offer` puts those back too.
    public func resumeWatching(showID: Int, joiningUndo offer: UUID? = nil) async {
        var restores: [UndoReversal] = []
        if let restore = await watchlist.removeRestorably(showID: showID) { restores.append(restore) }
        if let restore = await dismissed.removeRestorably(showID: showID) { restores.append(restore) }
        if let restore = await dropped.removeRestorably(showID: showID) { restores.append(restore) }
        guard let offer, !restores.isEmpty else { return }
        undo.extend(offer, reverse: {
            var failure: String?
            for restore in restores {
                let reason = await restore()
                failure = failure ?? reason
            }
            return failure
        })
    }

    /// Why any per-show status couldn't be read, or nil when all of them were.
    public var statusError: String? {
        let stores: [(phase: LoadPhase, message: String?)] = [
            (ratings.phase, ratings.errorMessage), (watchlist.phase, watchlist.errorMessage), (started.phase, started.errorMessage),
            (dismissed.phase, dismissed.errorMessage), (dropped.phase, dropped.errorMessage), (rewatches.phase, rewatches.errorMessage),
            (seasonRatings.phase, seasonRatings.errorMessage)
        ]
        return stores.first { $0.phase == .failed }.map { $0.message ?? DataError.unknownFailure }
    }

    private func pendingStatusLoads(includingLoaded: Bool = false) -> [@Sendable () async -> Void] {
        var loads: [@Sendable () async -> Void] = []
        if includingLoaded || ratings.phase.needsLoad { loads.append { [ratings] in await ratings.load() } }
        if includingLoaded || watchlist.phase.needsLoad { loads.append { [watchlist] in await watchlist.load() } }
        if includingLoaded || started.phase.needsLoad { loads.append { [started] in await started.load() } }
        if includingLoaded || dismissed.phase.needsLoad { loads.append { [dismissed] in await dismissed.load() } }
        if includingLoaded || dropped.phase.needsLoad { loads.append { [dropped] in await dropped.load() } }
        if includingLoaded || rewatches.phase.needsLoad { loads.append { [rewatches] in await rewatches.load() } }
        if includingLoaded || seasonRatings.phase.needsLoad { loads.append { [seasonRatings] in await seasonRatings.load() } }
        return loads
    }
}

public extension LibraryBackends {
    /// Every library backend reading and writing the member's Supabase tables.
    static func supabase(client: SupabaseClient) -> LibraryBackends {
        LibraryBackends(
            watched: SupabaseWatchedBackend(client: client),
            ratings: SupabaseShowRowBackend<ShowRating>(client: client),
            watchlist: SupabaseShowRowBackend<WatchlistItem>(client: client),
            started: SupabaseShowRowBackend<ShowStarted>(client: client),
            dismissed: SupabaseShowRowBackend<ShowDismissed>(client: client),
            dropped: SupabaseShowRowBackend<ShowDropped>(client: client),
            rewatches: SupabaseRewatchBackend(client: client),
            lists: SupabaseListsBackend(client: client),
            follows: SupabaseFollowsBackend(client: client),
            seasonRatings: SupabaseSeasonRatingBackend(client: client)
        )
    }
}
