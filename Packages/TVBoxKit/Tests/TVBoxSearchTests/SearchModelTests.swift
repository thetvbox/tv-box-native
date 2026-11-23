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
        SearchFixtures.model(tmdb: tmdb, sleep: sleep)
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
        let gate = AsyncGate()
        tmdb.configure { answers in
            answers.shows = shows
            answers.searchGate = gate
        }
        let model = makeModel()

        let stale = Task { await model.search("sev") }
        await gate.arrival()
        await model.search("bear")
        tmdb.configure { $0.shows = [] }
        await gate.open()
        await stale.value

        #expect(model.searchedQuery == "bear")
        #expect(model.results.count == 2)
    }

    @Test func anOldAnswerIsDroppedEvenWhenTheSameWordsAreSearchedAgain() async {
        let gate = AsyncGate()
        tmdb.configure { answers in
            answers.shows = shows
            answers.searchGate = gate
        }
        let model = makeModel()

        let stale = Task { await model.search("sev") }
        await gate.arrival()
        await model.search("bear")
        await model.search("sev")
        tmdb.configure { $0.failure = .notFound }
        await gate.open()
        await stale.value

        #expect(model.searchedQuery == "sev")
        #expect(model.resultsPhase == .loaded)
        #expect(model.errorMessage == nil)
    }

    @Test func trendingCancelledOnTheWayIsLoadedAgainNotFailed() async {
        tmdb.configure { $0.thrown = CancellationError() }
        let model = makeModel()

        await model.loadTrending()

        #expect(model.trendingPhase == .idle)
        #expect(model.errorMessage == nil)
    }

    @Test func aFailureThatArrivesAfterANewerQueryIsDropped() async {
        let gate = AsyncGate()
        tmdb.configure { answers in
            answers.shows = shows
            answers.searchGate = gate
        }
        let model = makeModel()

        let stale = Task { await model.search("sev") }
        await gate.arrival()
        await model.search("bear")
        tmdb.configure { $0.failure = .notFound }
        await gate.open()
        await stale.value

        #expect(model.errorMessage == nil)
        #expect(model.resultsPhase == .loaded)
    }

    @Test func aSearchWithNothingNewerLandsEvenIfItsTaskIsCancelled() async {
        let gate = AsyncGate()
        tmdb.configure { answers in
            answers.shows = shows
            answers.searchGate = gate
        }
        let model = makeModel()

        let search = Task { await model.search("sev") }
        await gate.arrival()
        search.cancel()
        await gate.open()
        await search.value

        #expect(model.resultsPhase == .loaded)
        #expect(model.results.count == 2)
    }

    @Test func eachTopServiceGetsAShelfOfItsPopularShowsInOrder() async {
        tmdb.configure { answers in
            answers.providerList = (1...6).map { SearchFixtures.provider($0, "Service \($0)", priority: $0) }
            answers.discovered = shows
        }
        let model = makeModel()

        await model.loadServiceShelves()
        #expect(model.serviceShelves.isEmpty)
        await model.loadFacets()
        await model.loadServiceShelves()

        #expect(model.topServices.count == 6)
        #expect(model.serviceShelves.map(\.name) == ["Service 1", "Service 2", "Service 3", "Service 4"])
        #expect(model.serviceShelves.first?.shows.map(\.name) == ["Severance", "The Bear"])
        #expect(Set(tmdb.discoverCalls.map(\.providerIDs)) == [[1], [2], [3], [4]])
        let calls = tmdb.discoverCalls.count
        await model.loadServiceShelves()
        #expect(tmdb.discoverCalls.count == calls)
    }

    @Test func aServiceWithNothingToShowGetsNoShelf() async {
        tmdb.configure { answers in
            answers.providerList = [SearchFixtures.provider(1, "Quiet", priority: 1)]
            answers.discovered = []
        }
        let model = makeModel()
        await model.loadFacets()

        await model.loadServiceShelves()

        #expect(model.serviceShelves.isEmpty)
    }
}
