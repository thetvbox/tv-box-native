import Foundation
import Testing
import TVBoxData
@testable import TVBoxSearch
import TVBoxTestSupport

struct SearchFacetsTests {
    private let drama = SearchFixtures.genre(18, "Drama")
    private let comedy = SearchFixtures.genre(35, "Comedy")
    private let war = SearchFixtures.genre(10_768, "War & Politics")

    private let shows = [
        SearchFixtures.show(1, "Severance", genres: [18]),
        SearchFixtures.show(2, "The Bear", genres: [18, 35]),
        SearchFixtures.show(3, "Shōgun", genres: [18, 10_768]),
        SearchFixtures.show(4, "Mystery", genres: nil)
    ]

    private let platforms: [Int: Set<String>] = [1: ["Apple TV+"], 2: ["Hulu"], 3: ["Hulu", "Disney Plus"]]

    @Test func noFiltersKeepsEveryShow() {
        #expect(SearchFacets.filter(shows, by: [], platformNames: platforms).count == 4)
    }

    @Test func servicesMatchAnyAndGenresMatchAnyButBothKindsMustMatch() {
        let hulu = SearchFacets.filter(shows, by: [.platform("Hulu")], platformNames: platforms)
        #expect(hulu.map(\.id) == [2, 3])

        let huluComedy = SearchFacets.filter(shows, by: [.platform("Hulu"), .genre(comedy)], platformNames: platforms)
        #expect(huluComedy.map(\.id) == [2])

        let comedyOrWar = SearchFacets.filter(shows, by: [.genre(comedy), .genre(war)], platformNames: platforms)
        #expect(comedyOrWar.map(\.id) == [2, 3])
    }

    @Test func eachOptionCountsAgainstTheOtherKindsPicksOnly() {
        let options = SearchFacets.options(
            for: shows, filters: [.platform("Hulu")], genres: [drama, comedy, war], platformNames: platforms
        )

        #expect(options.platforms.map(\.facet.name) == ["Apple TV+", "Disney Plus", "Hulu"])
        #expect(options.platforms.map(\.matches) == [1, 1, 2])
        #expect(options.genres.map(\.facet.name) == ["Comedy", "Drama", "War & Politics"])
        #expect(options.genres.map(\.matches) == [1, 2, 1])
        #expect(!options.isEmpty)
        #expect(options.genres.first?.id == "genre-35")
    }

    @Test func aPickedFilterStaysListedWhenNoShowHasIt() {
        let options = SearchFacets.options(
            for: shows, filters: [.platform("Netflix"), .genre(SearchFixtures.genre(99, "Documentary"))],
            genres: [drama], platformNames: platforms
        )

        #expect(options.platforms.first { $0.facet == .platform("Netflix") }?.matches == 0)
        #expect(options.genres.map(\.facet.name) == ["Documentary", "Drama"])
    }

    @Test func noShowsMeansNoOptions() {
        #expect(SearchFacets.options(for: [], filters: [], genres: [drama], platformNames: [:]).isEmpty)
    }

    @Test func aFacetIsNamedAfterItsServiceOrGenre() {
        #expect(SearchFacet.platform("Hulu").name == "Hulu")
        #expect(SearchFacet.platform("Hulu").id == "platform-Hulu")
        #expect(SearchFacet.genre(drama).name == "Drama")
    }
}
