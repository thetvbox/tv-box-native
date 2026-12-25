import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct RatedShowsTests {
    @Test func seasonsStandInForAShowUntilItHasItsOwnStars() {
        let rated = RatedShows(
            ratings: [DataFixtures.showRating(show: 1, rating: 5, at: "2026-01-01T00:00:00Z")],
            seasons: [
                DataFixtures.seasonRating(show: 1, season: 1, rating: 1),
                DataFixtures.seasonRating(show: 2, season: 1, rating: 4, at: "2026-02-01T00:00:00Z"),
                DataFixtures.seasonRating(show: 2, season: 2, rating: 3.5, at: "2026-03-01T00:00:00Z")
            ]
        )

        #expect(rated.rows.map(\.showID) == [2, 1])
        #expect(rated.rows.map(\.rating) == [4, 5], "to the nearest half star")
        #expect(rated.rows.first?.ratedAt == DataFixtures.date("2026-03-01T00:00:00Z"))
        #expect(rated.seasonCounts == [2: 2])
    }

    @Test func nothingRatedIsNoShowsAndNoAverage() {
        #expect(RatedShows(ratings: [], seasons: []).rows.isEmpty)
        #expect(RatedShows.average(of: []) == nil)
        #expect(RatedShows.average(of: [2, 5]) == 3.5)
    }
}
