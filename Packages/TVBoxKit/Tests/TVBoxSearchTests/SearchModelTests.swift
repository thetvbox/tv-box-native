import Foundation
import Testing
import TVBoxData
import TVBoxSearch
import TVBoxTestSupport

@MainActor
struct SearchModelTests {
    private let tmdb = FakeTmdbService()
    private let shows = [
        TmdbFixtures.decode(TmdbShowSummary.self, [
            "id": 1, "name": "Severance", "poster_path": NSNull(), "first_air_date": "2022-02-18", "vote_average": 8.4
        ]),
        TmdbFixtures.decode(TmdbShowSummary.self, [
            "id": 2, "name": "The Bear", "poster_path": "/bear.jpg", "first_air_date": NSNull(), "vote_average": 8.1
        ])
    ]

    private func makeModel(sleep: @escaping SearchModel.Sleeper = { _ in }) -> SearchModel {
        SearchModel(tmdb: tmdb, pause: .zero, sleep: sleep)
    }

    @Test func trendingLoadsOnceAndAFailureCanBeRetried() async {
        tmdb.configure { $0.failure = .notFound }
        let model = makeModel()

        await model.loadTrending()
        #expect(model.trendingPhase == .failed)
        #expect(model.errorMessage != nil)

        tmdb.configure { answers in
            answers.failure = nil
            answers.shows = shows
        }
        await model.loadTrending()
        tmdb.configure { $0.shows = [] }
        await model.loadTrending()
        #expect(model.trending.map(\.name) == ["Severance", "The Bear"])
        #expect(model.trendingPhase == .loaded)
    }

    @Test func aQueryFindsShowsAndClearingItGoesBackToTrending() async {
        tmdb.configure { $0.shows = shows }
        let model = makeModel()

        await model.search("  sev  ")
        #expect(model.isSearching)
        #expect(model.searchedQuery == "sev")
        #expect(model.results.count == 2)
        #expect(model.resultsPhase == .loaded)

        await model.search("   ")
        #expect(!model.isSearching)
        #expect(model.results.isEmpty)
        #expect(model.resultsPhase == .idle)
    }

    @Test func aFailedSearchSaysWhy() async {
        tmdb.configure { $0.failure = .notFound }
        let model = makeModel()

        await model.search("sev")

        #expect(model.resultsPhase == .failed)
        #expect(model.errorMessage != nil)
    }

    @Test func aSearchCancelledWhileWaitingForTypingToPauseDoesNothing() async {
        tmdb.configure { $0.shows = shows }
        let model = makeModel { _ in throw CancellationError() }

        await model.search("sev")

        #expect(!model.isSearching)
        #expect(model.resultsPhase == .idle)
    }

    @Test func anAnswerThatArrivesAfterANewerQueryIsDropped() async {
        tmdb.configure { $0.shows = shows }
        let model = makeModel()

        let stale = Task { await model.search("sev") }
        stale.cancel()
        await stale.value

        #expect(model.results.isEmpty)
    }

    @Test func aFailureThatArrivesAfterANewerQueryIsDropped() async {
        tmdb.configure { $0.failure = .notFound }
        let model = makeModel()

        let stale = Task { await model.search("sev") }
        stale.cancel()
        await stale.value

        #expect(model.errorMessage == nil)
    }
}
