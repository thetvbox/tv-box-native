import Foundation
import Supabase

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

    public init(
        watched: any WatchedBackend,
        ratings: any ShowRowBackend<ShowRating>,
        watchlist: any ShowRowBackend<WatchlistItem>,
        started: any ShowRowBackend<ShowStarted>,
        dismissed: any ShowRowBackend<ShowDismissed>,
        dropped: any ShowRowBackend<ShowDropped>,
        rewatches: any RewatchBackend,
        lists: any ListsBackend
    ) {
        self.watched = watched
        self.ratings = ratings
        self.watchlist = watchlist
        self.started = started
        self.dismissed = dismissed
        self.dropped = dropped
        self.rewatches = rewatches
        self.lists = lists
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

    public init(userID: UUID, backends: LibraryBackends, undo: UndoSlot = UndoSlot()) {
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
    }

    /// Loads every per-show status that hasn't loaded yet, all at once.
    public func loadStatuses() async {
        let loads = pendingStatusLoads()
        await withDiscardingTaskGroup { group in
            for load in loads { group.addTask { await load() } }
        }
    }

    private func pendingStatusLoads() -> [@Sendable () async -> Void] {
        var loads: [@Sendable () async -> Void] = []
        if ratings.phase.needsLoad { loads.append { [ratings] in await ratings.load() } }
        if watchlist.phase.needsLoad { loads.append { [watchlist] in await watchlist.load() } }
        if started.phase.needsLoad { loads.append { [started] in await started.load() } }
        if dismissed.phase.needsLoad { loads.append { [dismissed] in await dismissed.load() } }
        if dropped.phase.needsLoad { loads.append { [dropped] in await dropped.load() } }
        if rewatches.phase.needsLoad { loads.append { [rewatches] in await rewatches.load() } }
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
            lists: SupabaseListsBackend(client: client)
        )
    }
}
