import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

@MainActor
struct UserLibraryTests {
    private let ratings = FakeShowRowBackend<ShowRating>()
    private let watchlist = FakeShowRowBackend<WatchlistItem>()

    private func makeLibrary() -> UserLibrary {
        UserLibrary(userID: DataFixtures.userID, backends: .fakes(ratings: ratings, watchlist: watchlist))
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
        #expect(library.statusError == DataError.message(for: TestError()))

        watchlist.failure = nil
        ratings.failure = TestError()
        await library.loadStatuses()
        #expect(library.watchlist.phase == .loaded)
        #expect(library.ratings.phase == .loaded)
        #expect(library.statusError == nil)
    }

    @Test func pagesAskingTogetherOrSoonAfterShareOneRead() async {
        let library = makeLibrary()
        async let home: Void = library.refresh(.unlessRecent)
        async let profile: Void = library.refresh(.unlessRecent)
        _ = await (home, profile)
        await library.refresh(.unlessRecent)
        #expect(ratings.fetches == 1)

        await library.refresh(.always)
        #expect(ratings.fetches == 2)
    }

    @Test func aFailedReadIsAskedForAgain() async {
        ratings.failure = TestError()
        let library = makeLibrary()
        await library.refresh(.unlessRecent)
        ratings.failure = nil

        await library.refresh(.unlessRecent)
        #expect(ratings.fetches == 2)
        #expect(library.statusError == nil)
    }

    @Test func nothingIsReadForSomeoneWhoSignedOut() async {
        let library = makeLibrary()
        library.close()

        await library.refresh(.always)
        await library.follows.load()
        #expect(library.isClosed)
        #expect(ratings.fetches == 0)
        #expect(library.follows.phase == .idle)
    }

    @Test func aShowIsSavedForLaterThenTakenOffWithAnUndo() async {
        let library = makeLibrary()
        let show = ShowRef(id: 4, name: "Severance", posterPath: nil)

        await library.toggleWatchlist(show)
        #expect(library.watchlist.contains(showID: 4))
        await library.toggleWatchlist(show)
        #expect(!library.watchlist.contains(showID: 4))
        #expect(library.undo.current?.message == "Removed Severance from Watchlist")

        await library.undo.perform()
        #expect(library.watchlist.contains(showID: 4))
    }

    @Test func onlyAShowNotStartedOrTakenBackOutCanBeStarted() async {
        let watched = FakeWatchedBackend()
        watched.summaries = [DataFixtures.showSummary(show: 5, name: "Andor", watched: 1, total: 12)]
        let library = UserLibrary(userID: DataFixtures.userID, backends: .fakes(watched: watched))
        await library.loadStatuses()
        await library.watched.loadSummaries()
        #expect(library.canStart(showID: 4))
        #expect(!library.canStart(showID: 5), "it's under way")

        #expect(await library.startWatching(ShowRef(id: 4, name: "Severance", posterPath: nil)))
        #expect(!library.canStart(showID: 4))
        await library.dismissed.save(DataFixtures.dismissed(show: 4))
        #expect(library.canStart(showID: 4))
    }

    @Test func aStartOrSaveThatFailsIsSaidOnceForBoth() async {
        watchlist.failure = TestError()
        let library = makeLibrary()

        await library.saveForLater(ShowRef(id: 4, name: "Severance", posterPath: nil))
        #expect(library.shelfError != nil)

        library.dismissShelfError()
        #expect(library.shelfError == nil)
    }

    @Test func reloadingReadsEveryStatusAgain() async {
        let library = makeLibrary()
        await library.loadStatuses()
        watchlist.rows = [DataFixtures.watchlistItem(show: 4)]

        await library.loadStatuses()
        #expect(library.watchlist.rows.isEmpty)

        await library.refresh(.always)
        #expect(library.watchlist.contains(showID: 4))
    }

    @Test func resumingTakesTheShowOffTheWatchlistAndOutOfHiddenAndDropped() async {
        let started = FakeShowRowBackend<ShowStarted>()
        let dismissed = FakeShowRowBackend<ShowDismissed>()
        let dropped = FakeShowRowBackend<ShowDropped>()
        watchlist.rows = [DataFixtures.watchlistItem(show: 4), DataFixtures.watchlistItem(show: 5)]
        dismissed.rows = [DataFixtures.dismissed(show: 4)]
        dropped.rows = [DataFixtures.dropped(show: 4)]
        let library = UserLibrary(userID: DataFixtures.userID, backends: .fakes(
            ratings: ratings, watchlist: watchlist, started: started, dismissed: dismissed, dropped: dropped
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
        let library = UserLibrary(userID: DataFixtures.userID, backends: .fakes(ratings: ratings, watchlist: watchlist, dropped: dropped))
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
        let library = UserLibrary(userID: DataFixtures.userID, backends: .fakes(ratings: ratings, watchlist: watchlist))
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
