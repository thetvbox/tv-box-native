import Foundation
import Testing
import TVBoxActivity
import TVBoxData
import TVBoxTestSupport

@MainActor
struct TrendingModelTests {
    private let backend = FakePopularShowsBackend()
    private let tmdb = FakeTmdbService()

    init() {
        tmdb.configure { $0.shows = [TmdbFixtures.showSummary(9, "Everywhere")] }
    }

    private func popular(_ count: Int) -> [PopularShow] {
        (1...count).map { PopularShow(rank: $0, showID: $0, name: "Show \($0)", posterPath: nil, memberCount: 10 - $0) }
    }

    private func loadedModel() async -> TrendingModel {
        let streaming = StreamingResolver(tmdb: tmdb, overrides: FakeStreamingOverrideBackend())
        let model = TrendingModel(backend: backend, tmdb: tmdb, streaming: streaming, region: "US")
        await model.load()
        return model
    }

    @Test func ourOwnListWaitsForThreeShows() async {
        backend.shows = popular(2)
        let model = await loadedModel()
        #expect(model.phase == .loaded)
        #expect(model.popular.isEmpty)
        #expect(model.everywhere.map(\.name) == ["Everywhere"])

        backend.shows = popular(3)
        await model.refresh()
        #expect(model.popular.map(\.showID) == [1, 2, 3])
        await model.load()
        #expect(model.popular.count == 3)
    }

    @Test func firstShowsLeadWithOurOwnAndRepeatNone() async {
        backend.shows = popular(3)
        tmdb.configure { $0.shows = [TmdbFixtures.showSummary(2, "Show 2"), TmdbFixtures.showSummary(9, "Everywhere")] }
        #expect(await loadedModel().firstShows.map(\.id) == [1, 2, 3, 9])
    }

    @Test func postersSayWhereTheirShowsStream() async {
        backend.shows = popular(3)
        tmdb.configure { answers in
            answers.providers[1] = TmdbFixtures.decode(TmdbWatchProviders.self, [
                "id": 1, "results": ["US": ["flatrate": [
                    ["provider_id": 8, "provider_name": "Netflix", "logo_path": "/netflix.png", "display_priority": 1]
                ]]]
            ])
        }
        let model = await loadedModel()
        #expect(model.badges[1]?.name == "Netflix")
        #expect(model.popular.first?.ref == TmdbShowSummary(ShowRef(id: 1, name: "Show 1", posterPath: nil)).ref)
    }

    @Test func eitherListAloneIsEnough() async {
        backend.failure = TestError()
        #expect(await loadedModel().phase == .loaded)

        backend.failure = nil
        backend.shows = popular(3)
        tmdb.configure { $0.failure = .notFound }
        #expect(await loadedModel().phase == .loaded)
    }

    @Test func nothingFromEitherSaysWhyAndCanBeTriedAgain() async {
        tmdb.configure { $0.failure = .notFound }
        let model = await loadedModel()
        #expect(model.phase == .failed)
        #expect(model.errorMessage != nil)

        tmdb.configure { $0.failure = nil }
        await model.load()
        #expect(model.phase == .loaded)
        #expect(model.errorMessage == nil)
    }

    @Test func aReadCutShortStartsOver() async {
        tmdb.configure { $0.thrown = CancellationError() }
        #expect(await loadedModel().phase == .idle)
    }

    @Test func aLaterFailureKeepsWhatWasShown() async {
        let model = await loadedModel()
        tmdb.configure { $0.failure = .notFound }
        await model.refresh()
        #expect(model.phase == .loaded)
        #expect(!model.everywhere.isEmpty)
    }
}
