import Foundation
import Testing
import TVBoxData
import TVBoxSearch
import TVBoxTestSupport

@MainActor
struct SearchFilteringTests {
    private let tmdb = FakeTmdbService()
    private let drama = SearchFixtures.genre(18, "Drama")
    private let comedy = SearchFixtures.genre(35, "Comedy")
    private let trending = [SearchFixtures.show(1, "Severance", genres: [18]), SearchFixtures.show(2, "The Bear", genres: [18, 35])]

    init() {
        tmdb.configure { answers in
            answers.shows = trending
            answers.genres = [drama, comedy]
            answers.providerList = [
                SearchFixtures.provider(8, "Netflix", priority: 9, regional: 1),
                SearchFixtures.provider(15, "Hulu", priority: 2),
                SearchFixtures.provider(350, "Apple TV+", priority: 3)
            ]
            answers.providers[1] = SearchFixtures.streaming(show: 1, on: TmdbFixtures.provider(350, "Apple TV+"))
            answers.providers[2] = SearchFixtures.streaming(show: 2, on: TmdbFixtures.provider(15, "Hulu"))
            answers.discovered = [SearchFixtures.show(2, "The Bear", genres: [18, 35]), SearchFixtures.show(3, "Shōgun", genres: [18])]
        }
    }

    private func makeModel() -> SearchModel {
        SearchFixtures.model(tmdb: tmdb)
    }

    @Test func genresAndTheRegionsMostPopularServicesLoadOnce() async {
        let model = makeModel()

        await model.loadFacets()
        tmdb.configure { $0.genres = [] }
        await model.loadFacets()

        #expect(model.genres.map(\.name) == ["Comedy", "Drama"])
        #expect(model.popularPlatforms == ["Netflix", "Hulu", "Apple TV"])
    }

    @Test func facetsThatFailToLoadAreTriedAgainNextTime() async {
        let model = makeModel()
        tmdb.configure { $0.failure = .notFound }

        await model.loadFacets()
        #expect(model.genres.isEmpty)
        #expect(model.popularPlatforms.isEmpty)

        tmdb.configure { $0.failure = nil }
        await model.loadFacets()
        #expect(model.genres.map(\.name) == ["Comedy", "Drama"])
        #expect(model.popularPlatforms == ["Netflix", "Hulu", "Apple TV"])
    }

    @Test func servicesFilterOnceTheyAreKnown() async {
        let model = makeModel()
        await model.loadTrending()
        #expect(model.isResolvingPlatforms(for: [.platform("Hulu")]))
        #expect(!model.isResolvingPlatforms(for: [.genre(drama)]))

        await model.resolvePlatforms()
        await model.resolvePlatforms()

        #expect(!model.isResolvingPlatforms(for: [.platform("Hulu")]))
        #expect(model.logo(of: "Hulu") != nil)
        #expect(model.logo(of: "Tubi") == nil)
        #expect(model.shows(filteredBy: [.platform("Hulu")]).map(\.name) == ["The Bear"])
        let bear = model.shows(filteredBy: [.platform("Hulu")]).first?.id ?? 0
        #expect(model.badges[bear]?.name == "Hulu")
        #expect(model.options(for: []).platforms.map(\.facet.name) == ["Hulu", "Apple TV"])
        #expect(tmdb.watchProviderCalls.count == 2)
    }

    @Test func aServiceLookupThatFailsDoesNotLeaveTheFilterWaiting() async {
        let model = makeModel()
        await model.loadTrending()
        tmdb.configure { $0.thrown = URLError(.notConnectedToInternet) }

        await model.resolvePlatforms()

        #expect(!model.isResolvingPlatforms(for: [.platform("Hulu")]))
        tmdb.configure { $0.thrown = nil }
        await model.resolvePlatforms()
        #expect(model.shows(filteredBy: [.platform("Hulu")]).map(\.name) == ["The Bear"])
    }

    @Test func filteringWithNothingTypedBrowsesTheCatalog() async {
        let model = makeModel()
        await model.loadFacets()
        await model.loadTrending()

        await model.browse([.platform("Hulu"), .genre(comedy)])

        #expect(model.browsePhase == .loaded)
        #expect(tmdb.discoverCalls == [DiscoverRequest(providerIDs: [15], genreIDs: [35], region: "US")])
        #expect(model.pool.map(\.id) == [1, 2, 3])
        #expect(model.shows(filteredBy: [.genre(comedy)]).map(\.name) == ["The Bear"])

        await model.browse([])
        #expect(model.browsePhase == .idle)
        #expect(model.pool.map(\.id) == [1, 2])
    }

    @Test func aServiceTmdbDoesntListFindsNothingWithoutAsking() async {
        let model = makeModel()
        await model.loadFacets()

        await model.browse([.platform("Paramount+")])

        #expect(model.browsePhase == .loaded)
        #expect(model.browsed.isEmpty)
        #expect(tmdb.discoverCalls.isEmpty)
    }

    @Test func aFailedBrowseSaysSo() async {
        let model = makeModel()
        await model.loadFacets()
        tmdb.configure { $0.failure = .notFound }

        await model.browse([.genre(drama)])

        #expect(model.browsePhase == .failed)
        #expect(model.browsed.isEmpty)
    }

    @Test func aBrowseReplacedByNewerFiltersIsDropped() async {
        let gate = AsyncGate()
        tmdb.configure { $0.discoverGate = gate }
        let model = makeModel()

        let stale = Task { await model.browse([.genre(drama)]) }
        await gate.arrival()
        await model.browse([])
        await gate.open()
        await stale.value

        #expect(model.browsePhase == .idle)
        #expect(model.browsed.isEmpty)
    }

    @Test func aBrowseWithNothingNewerLandsEvenIfItsTaskIsCancelled() async {
        let gate = AsyncGate()
        tmdb.configure { $0.discoverGate = gate }
        let model = makeModel()

        let browse = Task { await model.browse([.genre(drama)]) }
        await gate.arrival()
        browse.cancel()
        await gate.open()
        await browse.value

        #expect(model.browsePhase == .loaded)
        #expect(model.browsed.map(\.id) == [2, 3])
    }

    @Test func whileSearchingTheFiltersWorkOnTheMatches() async {
        let model = makeModel()
        await model.loadTrending()
        tmdb.configure { $0.shows = [SearchFixtures.show(3, "Shōgun", genres: [18])] }

        await model.search("sho")

        #expect(model.pool.map(\.name) == ["Shōgun"])
        #expect(model.options(for: []).genres.map(\.facet) == [.genre(drama)])
    }
}
