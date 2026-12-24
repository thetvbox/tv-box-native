import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

@MainActor
struct WatchedStoreBatchTests {
    private let backend = FakeWatchedBackend(episodes: [
        DataFixtures.episode(show: 1, episode: 1), DataFixtures.episode(show: 1, episode: 2), DataFixtures.episode(show: 2, episode: 1)
    ])

    private func makeStore() -> WatchedStore {
        WatchedStore(backend: backend, userID: DataFixtures.userID)
    }

    @Test func severalShowsAreReadInOneRequestAndShownTogether() async {
        let store = makeStore()

        await store.load(showIDs: [1, 2, 3])

        #expect(backend.batches == [[1, 2, 3]])
        #expect(store.episodes(forShow: 1).count == 2)
        #expect(store.episodes(forShow: 2).count == 1)
        #expect(store.isLoaded(showID: 3), "a show with nothing watched is read too")
        #expect([1, 2, 3].allSatisfy { store.phase(forShow: $0) == .loaded })
        #expect(store.revision == 1)
    }

    @Test func aLongLibraryIsReadInAFewRequests() async {
        await makeStore().load(showIDs: Array(1...150))

        #expect(backend.batches.map(\.count) == [60, 60, 30])
    }

    @Test func readingNoShowsAsksForNothing() async {
        await makeStore().load(showIDs: [])

        #expect(backend.batches.isEmpty)
    }

    @Test func aFailedReadSaysSoForEveryShow() async {
        let store = makeStore()
        backend.failure = TestError()

        await store.load(showIDs: [1, 2])

        #expect(store.phase(forShow: 1) == .failed)
        #expect(store.phase(forShow: 2) == .failed)
        #expect(store.errorMessage == DataError.message(for: TestError()))
    }

    @Test func aCancelledReadLeavesTheShowsAsTheyWere() async {
        let store = makeStore()
        await store.load(showID: 1)
        backend.failure = CancellationError()

        await store.load(showIDs: [1, 2])

        #expect(store.phase(forShow: 1) == .loaded)
        #expect(store.phase(forShow: 2) == .idle)
        #expect(store.errorMessage == nil)
    }

    @Test func totalsChangeOnlyWhenAShowAddsUpDifferently() async {
        let store = makeStore()
        await store.load(showIDs: [1])
        let (revision, totals) = (store.revision, store.totalsRevision)

        await store.load(showIDs: [1])
        #expect(store.revision == revision + 1)
        #expect(store.totalsRevision == totals, "the same episodes add up to the same totals")

        await store.unmark(showID: 1, keys: [EpisodeKey(season: 1, episode: 2)])
        #expect(store.totalsRevision > totals)
        #expect(store.summaries.first?.watchedCount == 1)
    }

    @Test func readingTheSameRollupAgainChangesNothing() async {
        backend.summaries = [DataFixtures.showSummary(show: 5)]
        let store = makeStore()
        await store.loadSummaries()
        let totals = store.totalsRevision

        await store.loadSummaries()

        #expect(store.totalsRevision == totals)
    }
}
