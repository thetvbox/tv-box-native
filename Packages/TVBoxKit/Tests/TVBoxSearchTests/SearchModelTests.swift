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

    @Test func comingBackToAnAnsweredSearchLeavesItAsItIs() async {
        tmdb.configure { $0.shows = shows }
        let model = makeModel()
        await model.search("sev")
        tmdb.configure { $0.shows = [] }

        await model.search("sev")
        #expect(model.results.count == 2, "the answer on screen still stands")

        await model.search("bear")
        await model.search("sev")
        #expect(model.results.isEmpty, "another search in between asks again")
    }

    @Test func aFailedSearchSaysWhy() async {
        tmdb.configure { $0.failure = .notFound }
        let model = makeModel()

        await model.search("sev")

        #expect(model.resultsPhase == .failed)
        #expect(model.errorMessage != nil)
    }

    @Test func aSearchWaitsForTypingToPauseOnTheRealClock() async {
        tmdb.configure { $0.shows = shows }
        let defaults = UserDefaults(suiteName: "search-\(UUID().uuidString)") ?? .standard
        let streaming = StreamingResolver(tmdb: tmdb, overrides: FakeStreamingOverrideBackend())
        let services = SearchServices(tmdb: tmdb, streaming: streaming, guide: FakeStreamingGuideBackend(), region: "US")
        let model = SearchModel(services: services, recents: RecentSearches(defaults: defaults, userID: UUID()))

        await model.search("sev")

        #expect(model.resultsPhase == .loaded)
    }

    @Test func aSearchCancelledOnTheWayBackLeavesNoError() async {
        tmdb.configure { $0.thrown = CancellationError() }
        let model = makeModel()

        await model.search("sev")

        #expect(model.resultsPhase == .idle)
        #expect(model.errorMessage == nil)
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

    private let netflix = ServiceChart(
        service: "netflix",
        name: "Netflix",
        top: [ChartShow(tmdbID: 2, title: "The Bear"), ChartShow(tmdbID: 404, title: "Gone"), ChartShow(tmdbID: 1, title: "Severance")],
        leaving: [ChartShow(tmdbID: 1, title: "Severance", date: "2026-12-05")]
    )

    @Test func chartsLoadOnceAndTheirShowsAreReadFromTMDBForPosters() async {
        tmdb.configure { answers in
            answers.details = [1: TmdbFixtures.showDetail(id: 1, name: "Severance"), 2: TmdbFixtures.showDetail(id: 2, name: "The Bear")]
        }
        let guide = FakeStreamingGuideBackend(charts: [netflix])
        let model = SearchFixtures.model(tmdb: tmdb, guide: guide)

        await model.loadChartShows(for: "netflix")
        #expect(model.chartShows.isEmpty)
        await model.loadCharts()
        await model.loadCharts()
        #expect(guide.chartReads == 1)
        #expect(model.chartsPhase == .loaded)
        #expect(model.charts.map(\.name) == ["Netflix"])

        await model.loadChartShows(for: "netflix")
        #expect(model.shows(in: netflix.top).map(\.name) == ["The Bear", "Severance"])
        #expect(model.shows(in: netflix.leaving).map(\.id) == [1])
        await model.loadChartShows(for: "netflix")
        await model.loadChartShows(for: "hulu")
        #expect(model.chartShows.count == 2)
    }

    @Test func theFirstChartShowsUntilAnotherIsPicked() async {
        let apple = ServiceChart(service: "apple", name: "Apple TV", top: [ChartShow(tmdbID: 1, title: "Severance")])
        let model = SearchFixtures.model(tmdb: tmdb, guide: FakeStreamingGuideBackend(charts: [netflix, apple]))
        #expect(model.pickedChart == nil)
        await model.loadCharts()

        #expect(model.pickedChart?.service == "netflix")
        model.pickChart("apple")
        #expect(model.pickedChart?.service == "apple")
        model.pickChart("peacock")
        #expect(model.pickedChart?.service == "netflix")
    }

    @Test func searchGoesWithoutChartsWhenTheGuideFails() async {
        let guide = FakeStreamingGuideBackend(charts: [netflix])
        guide.fail(with: .unreadableResponse)
        let model = SearchFixtures.model(tmdb: tmdb, guide: guide)

        await model.loadCharts()

        #expect(model.chartsPhase == .failed)
        #expect(model.charts.isEmpty)
        guide.fail(with: nil)
        await model.loadCharts()
        #expect(model.charts.count == 1)
    }

    @Test func aCancelledChartsLoadIsTriedAgain() async {
        let guide = FakeStreamingGuideBackend(charts: [netflix])
        guide.throwCancellation()
        let model = SearchFixtures.model(tmdb: tmdb, guide: guide)

        await model.loadCharts()

        #expect(model.chartsPhase == .idle)
    }
}
