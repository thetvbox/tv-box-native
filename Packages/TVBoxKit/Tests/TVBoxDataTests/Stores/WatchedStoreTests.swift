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

        #expect(store.phase(forShow: 1) == .loaded)
        #expect(store.phase(forShow: 2) == .idle)
        #expect(store.episodes(forShow: 1).count == 2)
        #expect(store.watchedKeys(forShow: 1) == [EpisodeKey(season: 1, episode: 1), EpisodeKey(season: 1, episode: 2)])
        #expect(store.episodes(forShow: 2).isEmpty)
    }

    @Test func summariesComeFromLoadedEpisodesBeforeTheServersRollup() async {
        let (store, backend) = makeStore(episodes: [
            DataFixtures.episode(show: 1, episode: 1, at: "2026-01-01T00:00:00Z", runtime: 40, total: 9),
            DataFixtures.episode(show: 1, episode: 2, at: "2026-01-03T00:00:00Z", runtime: nil, total: 10)
        ])
        backend.summaries = [
            DataFixtures.showSummary(show: 1, watched: 7),
            DataFixtures.showSummary(show: 2, watched: 4),
            DataFixtures.showSummary(user: UUID(), show: 3)
        ]

        await store.loadSummaries()
        #expect(store.summariesPhase == .loaded)
        #expect(store.summaries.map(\.watchedCount).sorted() == [4, 7])

        await store.load(showID: 1)
        let local = store.summaries.first { $0.showID == 1 }
        #expect(local?.watchedCount == 2)
        #expect(local?.totalEpisodes == 10)
        #expect(local?.lastWatchedAt == DataFixtures.date("2026-01-03T00:00:00Z"))
        #expect(local?.lastWatchedAtUnknown == false)
        #expect(local?.runtimeMinutesSum == 40)
        #expect(store.summaries.count == 2)
    }

    @Test func aShowWithEveryEpisodeUnmarkedHasNoSummary() async {
        let (store, backend) = makeStore(episodes: [DataFixtures.episode(show: 1, episode: 1, unknown: true)])
        backend.summaries = [DataFixtures.showSummary(show: 1, watched: 1)]
        await store.loadSummaries()
        await store.load(showID: 1)
        #expect(store.summaries.first?.lastWatchedAtUnknown == true)

        await store.unmark(showID: 1, keys: [EpisodeKey(season: 1, episode: 1)])
        #expect(store.summaries.isEmpty)
    }

    @Test func aFailedSummaryLoadReportsTheError() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()

        await store.loadSummaries()

        #expect(store.summariesPhase == .failed)
        #expect(store.errorMessage == DataError.message(for: TestError()))
    }

    @Test func aFailedLoadReportsTheError() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()

        await store.load(showID: 1)

        #expect(store.phase(forShow: 1) == .failed)
        #expect(store.errorMessage == DataError.message(for: TestError()))
    }

    @Test func aCancelledLoadLeavesTheShowAsItWas() async {
        let (store, backend) = makeStore()
        await store.load(showID: 1)
        backend.failure = CancellationError()

        await store.load(showID: 1)

        #expect(store.phase(forShow: 1) == .loaded)
        #expect(store.errorMessage == nil)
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
        #expect(backend.upserted.first?.first?.watchedAt == EpisodeWatched.unknownDate)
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
        #expect(store.errorMessage == DataError.message(for: TestError()))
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

    @Test func undoingAMarkOnAShowNeverLoadedKeepsEpisodesWatchedBefore() async {
        let earlier = DataFixtures.episode(show: 1, episode: 1, at: "2025-05-05T00:00:00Z")
        let (store, backend) = makeStore(episodes: [earlier])

        await store.mark(show: show, totalEpisodes: nil, episodes: [info(1), info(2)], at: date, undoMessage: "Marked")
        await store.undo.perform()

        #expect(backend.episodes.map(\.key) == [EpisodeKey(season: 1, episode: 1)])
        #expect(backend.episodes.first?.watchedAt == earlier.watchedAt)
        #expect(store.episodes(forShow: 1).first?.watchedAt == earlier.watchedAt)
    }

    @Test func unmarkingOnAShowNeverLoadedRemovesTheSavedEpisodes() async {
        let (store, backend) = makeStore(episodes: [DataFixtures.episode(show: 1, episode: 1)])

        #expect(await store.unmark(showID: 1, keys: [EpisodeKey(season: 1, episode: 1)]))

        #expect(backend.episodes.isEmpty)
    }

    @Test func aMarkOnAShowThatCannotBeLoadedIsRefused() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()

        #expect(await !store.mark(show: show, totalEpisodes: nil, episodes: [info(1)], at: date))
        #expect(await !store.unmark(showID: 1, keys: [EpisodeKey(season: 1, episode: 1)]))
        #expect(backend.upserted.isEmpty)
    }

    @Test func whenTheDeleteFailsAfterTheSaveTheStoreTakesTheServersRows() async {
        let earlier = DataFixtures.episode(show: 1, episode: 1, at: "2025-05-05T00:00:00Z")
        let (store, backend) = makeStore(episodes: [earlier])
        await store.load(showID: 1)
        await store.mark(show: show, totalEpisodes: nil, episodes: [info(1), info(2)], at: date, undoMessage: "Marked")
        backend.deleteFailure = TestError()

        await store.undo.perform()

        let saved = backend.episodes.filter { $0.showID == 1 }
        #expect(Set(store.episodes(forShow: 1).map(\.key)) == Set(saved.map(\.key)))
        #expect(store.episodes(forShow: 1).first { $0.episodeNumber == 1 }?.watchedAt == earlier.watchedAt)
        #expect(store.errorMessage == DataError.message(for: TestError()))
    }

    @Test func aFailedMarkOnlyRollsBackItsOwnEpisodesWhenMarksOverlap() async {
        let (store, backend) = makeStore()
        await store.load(showID: 1)
        backend.yieldsBeforeSaving = true
        backend.failingEpisodes = [EpisodeKey(season: 1, episode: 1)]

        async let first = store.mark(show: show, totalEpisodes: nil, episodes: [info(1)], at: date)
        async let second = store.mark(show: show, totalEpisodes: nil, episodes: [info(2)], at: date)
        let results = await (first, second)

        #expect(results == (false, true))
        #expect(store.watchedKeys(forShow: 1) == [EpisodeKey(season: 1, episode: 2)])
    }

    @Test func aSavedEpisodeSurvivesAReloadThatFinishesFirst() async {
        let (store, backend) = makeStore()
        await store.load(showID: 1)
        backend.yieldsBeforeSaving = true

        async let marked = store.mark(show: show, totalEpisodes: nil, episodes: [info(1)], at: date)
        async let reloaded: Void = store.load(showID: 1)
        _ = await (marked, reloaded)

        #expect(store.watchedKeys(forShow: 1) == [EpisodeKey(season: 1, episode: 1)])
    }

    @Test func eachShowKeepsItsOwnLoadState() async {
        let (store, backend) = makeStore(episodes: [DataFixtures.episode(show: 1, episode: 1)])
        await store.load(showID: 1)
        backend.failure = TestError()
        await store.load(showID: 2)

        #expect(store.phase(forShow: 1) == .loaded)
        #expect(store.phase(forShow: 2) == .failed)
    }
}
