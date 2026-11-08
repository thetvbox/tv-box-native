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
            lists: FakeListsBackend()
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
