import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

@MainActor
struct UserLibraryTests {
    private let ratings = FakeShowRowBackend<ShowRating>()
    private let watchlist = FakeShowRowBackend<WatchlistItem>()

    private func makeLibrary() -> UserLibrary {
        UserLibrary(userID: DataFixtures.userID, backends: LibraryBackends(
            watched: FakeWatchedBackend(),
            ratings: ratings,
            watchlist: watchlist,
            started: FakeShowRowBackend<ShowStarted>(),
            dismissed: FakeShowRowBackend<ShowDismissed>(),
            dropped: FakeShowRowBackend<ShowDropped>(),
            rewatches: FakeRewatchBackend(),
            lists: FakeListsBackend(),
            follows: FakeFollowsBackend(), seasonRatings: FakeSeasonRatingBackend()
        ))
    }

    @Test func everyStoreSharesTheLibrarysUndo() {
        let library = makeLibrary()

        #expect(library.watched.undo === library.undo)
        #expect(library.ratings.undo === library.undo)
        #expect(library.lists.undo === library.undo)
        #expect(library.rewatches.undo === library.undo)
        #expect(library.userID == DataFixtures.userID)
    }

    @Test func statusesLoadOnceAndAFailedLoadIsRetried() async {
        watchlist.failure = TestError()
        let library = makeLibrary()

        await library.loadStatuses()
        #expect(library.ratings.phase == .loaded)
        #expect(library.watchlist.phase == .failed)
        #expect(library.started.phase == .loaded)
        #expect(library.dismissed.phase == .loaded)
        #expect(library.dropped.phase == .loaded)
        #expect(library.rewatches.phase == .loaded)

        watchlist.failure = nil
        ratings.failure = TestError()
        await library.loadStatuses()
        #expect(library.watchlist.phase == .loaded)
        #expect(library.ratings.phase == .loaded)
    }

    @Test func reloadingReadsEveryStatusAgain() async {
        let library = makeLibrary()
        await library.loadStatuses()
        watchlist.rows = [DataFixtures.watchlistItem(show: 4)]

        await library.loadStatuses()
        #expect(library.watchlist.rows.isEmpty)

        await library.reloadStatuses()
        #expect(library.watchlist.contains(showID: 4))
    }

    @Test func resumingTakesTheShowOffTheWatchlistAndOutOfHiddenAndDropped() async {
        let started = FakeShowRowBackend<ShowStarted>()
        let dismissed = FakeShowRowBackend<ShowDismissed>()
        let dropped = FakeShowRowBackend<ShowDropped>()
        watchlist.rows = [DataFixtures.watchlistItem(show: 4), DataFixtures.watchlistItem(show: 5)]
        dismissed.rows = [DataFixtures.dismissed(show: 4)]
        dropped.rows = [DataFixtures.dropped(show: 4)]
        let library = UserLibrary(userID: DataFixtures.userID, backends: LibraryBackends(
            watched: FakeWatchedBackend(), ratings: ratings, watchlist: watchlist, started: started,
            dismissed: dismissed, dropped: dropped, rewatches: FakeRewatchBackend(), lists: FakeListsBackend(),
            follows: FakeFollowsBackend(), seasonRatings: FakeSeasonRatingBackend()
        ))
        await library.loadStatuses()

        await library.resumeWatching(showID: 4)

        #expect(library.watchlist.rows.map(\.showID) == [5])
        #expect(!library.dismissed.contains(showID: 4))
        #expect(!library.dropped.contains(showID: 4))
        #expect(library.undo.current == nil)
    }

    @Test func undoingTheMarkThatResumedAShowPutsItsRowsBackWhereTheyWere() async throws {
        let dropped = FakeShowRowBackend<ShowDropped>()
        watchlist.rows = [DataFixtures.watchlistItem(show: 5), DataFixtures.watchlistItem(show: 4), DataFixtures.watchlistItem(show: 6)]
        dropped.rows = [DataFixtures.dropped(show: 4)]
        let library = UserLibrary(userID: DataFixtures.userID, backends: LibraryBackends(
            watched: FakeWatchedBackend(), ratings: ratings, watchlist: watchlist, started: FakeShowRowBackend(),
            dismissed: FakeShowRowBackend(), dropped: dropped, rewatches: FakeRewatchBackend(), lists: FakeListsBackend(),
            follows: FakeFollowsBackend(), seasonRatings: FakeSeasonRatingBackend()
        ))
        await library.loadStatuses()
        var markUndone = false
        library.undo.offer("Marked") { markUndone = true; return nil }
        let offer = try #require(library.undo.current?.id)

        await library.resumeWatching(showID: 4, joiningUndo: offer)
        #expect(library.watchlist.rows.map(\.showID) == [5, 6])
        await library.undo.perform()

        #expect(markUndone)
        #expect(library.watchlist.rows.map(\.showID) == [5, 4, 6])
        #expect(library.dropped.contains(showID: 4))
    }

    @Test func resumingWithoutAnOfferToJoinOffersNothing() async {
        watchlist.rows = [DataFixtures.watchlistItem(show: 4)]
        let library = UserLibrary(userID: DataFixtures.userID, backends: LibraryBackends(
            watched: FakeWatchedBackend(), ratings: ratings, watchlist: watchlist, started: FakeShowRowBackend(),
            dismissed: FakeShowRowBackend(), dropped: FakeShowRowBackend(), rewatches: FakeRewatchBackend(),
            lists: FakeListsBackend(), follows: FakeFollowsBackend(), seasonRatings: FakeSeasonRatingBackend()
        ))
        await library.loadStatuses()
        library.undo.offer("Something else") { nil }
        let unrelated = library.undo.current?.id

        await library.resumeWatching(showID: 4, joiningUndo: UUID())

        #expect(library.undo.current?.id == unrelated)
        await library.undo.perform()
        #expect(!library.watchlist.contains(showID: 4))
    }

    @Test func theSupabaseLibraryReadsTheMembersWatchesFromSupabase() async throws {
        let server = StubServer { _ in .json("[]") }
        let library = UserLibrary(userID: DataFixtures.userID, backends: .supabase(client: server.makeClient()))

        await library.watched.load(showID: 7)
        await library.loadStatuses()
        await library.lists.load()

        #expect(library.watched.phase(forShow: 7) == .loaded)
        #expect(library.watchlist.phase == .loaded)
        #expect(server.requests.contains { $0.path == "/rest/v1/episode_watched" })
    }

    @Test func onlyUnreadOrFailedRowsNeedLoading() {
        #expect(LoadPhase.idle.needsLoad)
        #expect(LoadPhase.failed.needsLoad)
        #expect(!LoadPhase.loading.needsLoad)
        #expect(!LoadPhase.loaded.needsLoad)
    }
}
