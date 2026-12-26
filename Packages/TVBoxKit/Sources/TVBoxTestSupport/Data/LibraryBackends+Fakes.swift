import TVBoxData

public extension LibraryBackends {
    /// Every backend a library needs, each an empty fake unless given.
    static func fakes(
        watched: any WatchedBackend = FakeWatchedBackend(),
        ratings: any ShowRowBackend<ShowRating> = FakeShowRowBackend<ShowRating>(),
        watchlist: any ShowRowBackend<WatchlistItem> = FakeShowRowBackend<WatchlistItem>(),
        started: any ShowRowBackend<ShowStarted> = FakeShowRowBackend<ShowStarted>(),
        dismissed: any ShowRowBackend<ShowDismissed> = FakeShowRowBackend<ShowDismissed>(),
        dropped: any ShowRowBackend<ShowDropped> = FakeShowRowBackend<ShowDropped>(),
        rewatches: any RewatchBackend = FakeRewatchBackend(),
        lists: any ListsBackend = FakeListsBackend(),
        follows: any FollowsBackend = FakeFollowsBackend(),
        seasonRatings: any SeasonRatingBackend = FakeSeasonRatingBackend()
    ) -> LibraryBackends {
        LibraryBackends(
            watched: watched, ratings: ratings, watchlist: watchlist, started: started, dismissed: dismissed,
            dropped: dropped, rewatches: rewatches, lists: lists, follows: follows, seasonRatings: seasonRatings
        )
    }
}
