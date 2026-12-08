import Testing
import TVBoxData
import TVBoxSearch
import TVBoxTestSupport

@MainActor
struct SearchChartLoadingTests {
    private let tmdb = FakeTmdbService()
    private let netflix = ServiceChart(
        service: "netflix",
        name: "Netflix",
        top: [ChartShow(tmdbID: 2, title: "The Bear"), ChartShow(tmdbID: 404, title: "Gone")],
        arriving: [ChartShow(tmdbID: 1, title: "Severance")]
    )
    private let apple = ServiceChart(service: "apple", name: "Apple TV", top: [ChartShow(tmdbID: 3, title: "Andor")])

    private func makeModel() async -> SearchModel {
        tmdb.configure { answers in
            answers.details = [
                1: TmdbFixtures.showDetail(id: 1, name: "Severance"),
                2: TmdbFixtures.showDetail(id: 2, name: "The Bear"),
                3: TmdbFixtures.showDetail(id: 3, name: "Andor")
            ]
        }
        let model = SearchFixtures.model(tmdb: tmdb, guide: FakeStreamingGuideBackend(charts: [netflix, apple]))
        await model.loadCharts()
        return model
    }

    @Test func aChartWaitsUntilItsShowsAreReadAndAShowTMDBLacksStopsTheWait() async {
        let model = await makeModel()
        #expect(model.isLoading(netflix.top))
        #expect(model.isLoading(netflix.arriving))

        await model.loadChartShows(for: "netflix")

        #expect(!model.isLoading(netflix.top))
        #expect(model.shows(in: netflix.top).map(\.name) == ["The Bear"])
        #expect(model.shows(in: netflix.arriving).map(\.name) == ["Severance"])
        #expect(model.isLoading(apple.top), "another service's chart is read only when asked for")
    }

    @Test func everyServicesTopTenIsReadAheadSoPickingOneIsInstant() async {
        let model = await makeModel()

        await model.prefetchChartTops()

        #expect(model.shows(in: apple.top).map(\.name) == ["Andor"])
        #expect(!model.isLoading(apple.top))
        #expect(model.isLoading(netflix.arriving), "only the Top 10s are read ahead")
    }

    @Test func aCancelledReadKeepsWhatArrivedAndAsksAgainForTheRest() async {
        let model = await makeModel()

        let reading = Task {
            await model.loadChartShows(for: "netflix")
            await model.prefetchChartTops()
        }
        reading.cancel()
        await reading.value

        #expect(model.shows(in: netflix.top).map(\.name) == ["The Bear"])
        #expect(model.isLoading(netflix.top), "the show it couldn't find is asked for again")
        #expect(model.isLoading(apple.top), "reading ahead stops")
        await model.loadChartShows(for: "netflix")
        #expect(!model.isLoading(netflix.top))
    }
}
