import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

@MainActor
struct WatchedStoreTests {
    private let userID = DataFixtures.userID
    private let show = ShowRef(id: 1, name: "Severance", posterPath: nil)
    private let date = Date(timeIntervalSince1970: 1_000)

    private func makeStore(episodes: [EpisodeWatched] = []) -> (WatchedStore, FakeWatchedBackend) {
        let backend = FakeWatchedBackend(episodes: episodes)
        return (WatchedStore(backend: backend, userID: userID), backend)
    }

    private func info(_ episode: Int, season: Int = 1) -> EpisodeInfo {
        EpisodeInfo(key: EpisodeKey(season: season, episode: episode), name: "Episode \(episode)", runtimeMinutes: 40)
    }

    @Test func loadingReadsTheShowsEpisodes() async {
        let (store, _) = makeStore(episodes: [DataFixtures.episode(show: 1, episode: 1), DataFixtures.episode(show: 1, episode: 2)])
        await store.load(showID: 1)

        #expect(store.phase == .loaded)
        #expect(store.episodes(forShow: 1).count == 2)
        #expect(store.watchedKeys(forShow: 1) == [EpisodeKey(season: 1, episode: 1), EpisodeKey(season: 1, episode: 2)])
        #expect(store.episodes(forShow: 2).isEmpty)
    }

    @Test func aFailedLoadReportsTheError() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()

        await store.load(showID: 1)

        #expect(store.phase == .failed)
        #expect(store.errorMessage == "boom")
    }

    @Test func markingAddsTheEpisodesAndSavesThem() async {
        let (store, backend) = makeStore()

        let marked = await store.mark(show: show, totalEpisodes: 9, episodes: [info(1), info(2)], at: date)

        #expect(marked)
        #expect(store.watchedKeys(forShow: 1).count == 2)
        #expect(backend.upserted.first?.map(\.episodeNumber) == [1, 2])
        #expect(backend.upserted.first?.first?.showTotalEpisodes == 9)
        #expect(store.undo.current == nil)
    }

    @Test func markingCanRecordAnUnknownDate() async {
        let (store, backend) = makeStore()
        await store.mark(show: show, totalEpisodes: nil, episodes: [info(1)], at: date, dateUnknown: true)
        #expect(backend.upserted.first?.first?.watchedAtUnknown == true)
    }

    @Test func markingAnAlreadyWatchedEpisodeReplacesIt() async {
        let (store, _) = makeStore(episodes: [DataFixtures.episode(show: 1, episode: 1)])
        await store.load(showID: 1)

        await store.mark(show: show, totalEpisodes: nil, episodes: [info(1)], at: date)

        #expect(store.episodes(forShow: 1).count == 1)
        #expect(store.episodes(forShow: 1).first?.watchedAt == date)
    }

    @Test func undoingAMarkRemovesNewEpisodesAndRestoresOverwrittenOnes() async {
        let earlier = DataFixtures.episode(show: 1, episode: 1, at: "2025-05-05T00:00:00Z")
        let (store, backend) = makeStore(episodes: [earlier])
        await store.load(showID: 1)
        await store.mark(show: show, totalEpisodes: nil, episodes: [info(1), info(2)], at: date, undoMessage: "Marked")
        #expect(store.undo.current?.message == "Marked")

        await store.undo.perform()

        #expect(store.watchedKeys(forShow: 1) == [EpisodeKey(season: 1, episode: 1)])
        #expect(store.episodes(forShow: 1).first?.watchedAt == earlier.watchedAt)
        #expect(backend.deleted.last == [EpisodeKey(season: 1, episode: 2)])
    }

    @Test func aFailedMarkRestoresTheEpisodes() async {
        let (store, backend) = makeStore(episodes: [DataFixtures.episode(show: 1, episode: 1)])
        await store.load(showID: 1)
        backend.failure = TestError()

        let marked = await store.mark(show: show, totalEpisodes: nil, episodes: [info(2)], at: date, undoMessage: "Marked")

        #expect(!marked)
        #expect(store.watchedKeys(forShow: 1) == [EpisodeKey(season: 1, episode: 1)])
        #expect(store.errorMessage == "boom")
        #expect(store.undo.current == nil)
    }

    @Test func aFailedMarkOnAShowNeverLoadedLeavesNothing() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()
        await store.mark(show: show, totalEpisodes: nil, episodes: [info(1)], at: date)
        #expect(store.episodes(forShow: 1).isEmpty)
    }

    @Test func unmarkingRemovesTheEpisodes() async {
        let (store, backend) = makeStore(episodes: [DataFixtures.episode(show: 1, episode: 1), DataFixtures.episode(show: 1, episode: 2)])
        await store.load(showID: 1)

        let unmarked = await store.unmark(showID: 1, keys: [EpisodeKey(season: 1, episode: 1)])

        #expect(unmarked)
        #expect(store.watchedKeys(forShow: 1) == [EpisodeKey(season: 1, episode: 2)])
        #expect(backend.deleted == [[EpisodeKey(season: 1, episode: 1)]])
    }

    @Test func unmarkingEpisodesThatWereNeverWatchedDoesNothing() async {
        let (store, backend) = makeStore()
        #expect(await store.unmark(showID: 1, keys: [EpisodeKey(season: 1, episode: 1)]))
        #expect(backend.deleted.isEmpty)
    }

    @Test func undoingAnUnmarkMarksTheEpisodesAgain() async {
        let (store, backend) = makeStore(episodes: [DataFixtures.episode(show: 1, episode: 1)])
        await store.load(showID: 1)
        await store.unmark(showID: 1, keys: [EpisodeKey(season: 1, episode: 1)], undoMessage: "Unmarked")
        #expect(store.undo.current?.message == "Unmarked")

        await store.undo.perform()

        #expect(store.watchedKeys(forShow: 1) == [EpisodeKey(season: 1, episode: 1)])
        #expect(backend.upserted.last?.count == 1)
    }

    @Test func aFailedDeleteRestoresTheEpisodes() async {
        let (store, backend) = makeStore(episodes: [DataFixtures.episode(show: 1, episode: 1)])
        await store.load(showID: 1)
        backend.deleteFailure = TestError()

        let unmarked = await store.unmark(showID: 1, keys: [EpisodeKey(season: 1, episode: 1)], undoMessage: "Unmarked")

        #expect(!unmarked)
        #expect(store.watchedKeys(forShow: 1) == [EpisodeKey(season: 1, episode: 1)])
        #expect(store.undo.current == nil)
    }
}
