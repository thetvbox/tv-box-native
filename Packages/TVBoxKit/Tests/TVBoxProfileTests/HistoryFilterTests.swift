import Foundation
import Testing
import TVBoxData
@testable import TVBoxProfile
import TVBoxTestSupport

struct HistoryFilterTests {
    private let shows = ShowActivitySummary.summarize(
        ratings: [DataFixtures.showRating(show: 1, rating: 4.5), DataFixtures.showRating(show: 2, rating: 2)],
        summaries: [DataFixtures.showSummary(show: 3, watched: 10, total: 10)]
    )

    private let details: [Int: TmdbShowDetail] = [
        1: HistoryFilterTests.detail(id: 1, genre: "Drama", aired: "2014-05-01", country: "GB", status: "Ended"),
        2: HistoryFilterTests.detail(id: 2, genre: "Comedy", aired: "2022-06-23", country: "US", status: "Returning Series")
    ]

    private let platforms: [Int: Set<String>] = [1: ["Netflix"], 3: ["Hulu"]]

    /// An English-language show's details.
    private static func detail(id: Int, genre: String, aired: String, country: String, status: String) -> TmdbShowDetail {
        TmdbFixtures.decode(TmdbShowDetail.self, [
            "id": id, "name": "Show \(id)", "overview": "", "poster_path": NSNull(), "backdrop_path": NSNull(),
            "first_air_date": aired, "genres": [["id": id, "name": genre]], "number_of_seasons": 1, "number_of_episodes": 10,
            "status": status, "origin_country": [country], "original_language": "en", "seasons": [],
            "external_ids": ["imdb_id": NSNull()]
        ])
    }

    private func apply(_ filter: HistoryFilter) -> [Int] {
        HistoryFiltering.apply(filter, to: shows, details: details, platformNames: platforms).map(\.showID)
    }

    @Test func noFilterKeepsEveryShow() {
        #expect(apply(HistoryFilter()) == [1, 2, 3])
        #expect(!HistoryFilter().isActive)
    }

    @Test func ratingFiltersReadTheMembersOwnRatings() {
        var filter = HistoryFilter()
        filter.rated = .rated
        #expect(apply(filter) == [1, 2])
        filter.rated = .unrated
        #expect(apply(filter) == [3])
        filter = HistoryFilter()
        filter.minimumRating = 4
        #expect(apply(filter) == [1])
        #expect(filter.activeCount == 1)
    }

    @Test func detailFiltersMatchAnyPickWithinAKind() {
        var filter = HistoryFilter()
        filter.genres = ["Drama", "Comedy"]
        #expect(apply(filter) == [1, 2])
        filter.decades = [2010]
        #expect(apply(filter) == [1])
        filter = HistoryFilter()
        filter.countries = ["US"]
        filter.languages = ["en"]
        filter.statuses = ["Returning Series"]
        #expect(apply(filter) == [2])
        #expect(filter.activeCount == 3)
    }

    @Test func serviceFiltersUseWhereShowsStream() {
        var filter = HistoryFilter()
        filter.platforms = ["Hulu"]
        #expect(apply(filter) == [3])
    }

    @Test func theChoicesComeFromTheShowsThemselves() {
        let facets = HistoryFiltering.facets(shows, details: details, platformNames: platforms)
        #expect(facets.genres == ["Comedy", "Drama"])
        #expect(facets.decades == [2020, 2010])
        #expect(facets.countries == ["GB", "US"])
        #expect(facets.languages == ["en"])
        #expect(facets.platforms == ["Hulu", "Netflix"])
        #expect(facets.statuses == ["Ended", "Returning Series"])
    }

    @Test func aShowWithNoDateHasNoDecade() {
        let undated = TmdbFixtures.decode(TmdbShowDetail.self, [
            "id": 9, "name": "Show", "overview": "", "poster_path": NSNull(), "backdrop_path": NSNull(),
            "first_air_date": NSNull(), "genres": [], "number_of_seasons": 0, "number_of_episodes": NSNull(),
            "status": NSNull(), "origin_country": [], "original_language": NSNull(), "seasons": [],
            "external_ids": NSNull()
        ])
        #expect(HistoryFiltering.decade(undated) == nil)
    }
}
