import Foundation
import Testing
import TVBoxData
import TVBoxProfile
import TVBoxTestSupport

@MainActor
struct ProfileRestoreTests {
    private let tmdb = FakeTmdbService()
    private let watched = FakeWatchedBackend()
    private let ratings = FakeShowRowBackend<ShowRating>()
    private let watchlist = FakeShowRowBackend<WatchlistItem>()

    private func makeModel(readKept: (@Sendable () async -> LibrarySnapshot?)? = nil) -> ProfileModel {
        let library = UserLibrary(userID: DataFixtures.userID, backends: .fakes(watched: watched, ratings: ratings, watchlist: watchlist))
        let catalog = ShowCatalog(tmdb: tmdb, tvmaze: FakeTvmazeService(), splits: FakeSeasonSplitBackend())
        let services = ProfileServices(
            watched: watched, catalog: catalog,
            streaming: StreamingResolver(tmdb: tmdb, overrides: FakeStreamingOverrideBackend()), region: "US"
        )
        return ProfileModel(library: library, services: services, readKept: readKept)
    }

    /// Built once, since fixtures with ids draw a fresh one each time.
    private let kept: LibrarySnapshot = {
        var kept = LibrarySnapshot()
        kept.ratings = [DataFixtures.showRating(show: 1, name: "Severance", rating: 5)]
        kept.summaries = [DataFixtures.showSummary(show: 1, name: "Severance", watched: 9, total: 9)]
        kept.dated = [DataFixtures.episode(show: 1, name: "Severance", episode: 1, at: "2026-03-01T12:00:00Z")]
        kept.undated = [DataFixtures.undatedSummary(show: 3, name: "Lost")]
        kept.activityMatches = [1: "days at the office"]
        return kept
    }()

    @Test func aProfileKeptFromLastLaunchShowsItsDiaryAndStatsAtOnce() async {
        let model = makeModel()

        model.restore(kept)

        #expect(model.diary.count == 2, "the kept episode and, on its own day, the rating")
        #expect(model.undatedDiary.count == 1)
        #expect(model.stats == ProfileStats(ratings: kept.ratings, summaries: kept.summaries))
        #expect(model.snapshot == kept)
        watched.failure = TestError()
        await model.load()
        #expect(model.phase == .loaded, "kept rows keep showing when the server can't be read")
    }

    @Test func aProfileAlreadyReadIgnoresOlderKeptRows() async {
        let model = makeModel()
        await model.load()

        model.restore(kept)

        #expect(model.diary.isEmpty)
        #expect(model.snapshot.dated.isEmpty)
    }

    @Test func aProfileReadsWhatWasKeptOnceWhenItFirstLoads() async {
        let kept = kept
        let model = makeModel { kept }
        watched.failure = TestError()

        await model.load()

        #expect(model.phase == .loaded, "kept rows keep showing when the server can't be read")
        #expect(model.snapshot.dated == kept.dated)
        #expect(model.diary.count == 2, "the kept episode and, on its own day, the rating")
    }

    @Test func aProfileWithNothingKeptFailsWhenTheServerDoes() async {
        let model = makeModel { nil }
        watched.failure = TestError()

        await model.load()

        #expect(model.phase == .failed)
    }

    @Test func aSavedShowIsStartedFromTheProfile() async {
        watchlist.rows = [DataFixtures.watchlistItem(show: 50, name: "Slow Horses")]
        let model = makeModel()
        await model.load()
        let horses = ShowRef(id: 50, name: "Slow Horses", posterPath: nil)
        #expect(model.canStart(horses))

        await model.startWatching(horses)

        #expect(!model.canStart(horses))
        #expect(model.watchlist.isEmpty)
    }

    @Test func aRefreshCutShortReadsAgainNextTime() async {
        let model = makeModel()
        let reading = Task { await model.load() }
        reading.cancel()
        await reading.value
        #expect(model.phase == .idle)

        await model.load()
        #expect(model.phase == .loaded)
    }
}
