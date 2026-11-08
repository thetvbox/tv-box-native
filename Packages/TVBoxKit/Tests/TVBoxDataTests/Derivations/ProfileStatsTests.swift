import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct ProfileStatsTests {
    @Test func statsCountRatingsFinishedShowsEpisodesAndHours() {
        let ratings = [DataFixtures.showRating(show: 1, rating: 4.5), DataFixtures.showRating(show: 2, rating: 3)]
        let summaries = [
            DataFixtures.showSummary(show: 1, watched: 10, total: 10),
            DataFixtures.showSummary(show: 3, watched: 5, total: 20)
        ]

        let stats = ProfileStats(ratings: ratings, summaries: summaries)

        #expect(stats.showsRated == 2)
        #expect(stats.finished == 1)
        #expect(stats.episodesWatched == 15)
        #expect(stats.hoursWatched == 10)
    }

    @Test func theDistributionHasEveryHalfStarWithItsShowsAndAnAverage() {
        let ratings = [
            DataFixtures.showRating(show: 1, rating: 4.5, at: "2026-01-01T00:00:00Z"),
            DataFixtures.showRating(show: 2, rating: 4.5, at: "2026-02-01T00:00:00Z"),
            DataFixtures.showRating(show: 3, rating: 1)
        ]

        let distribution = RatingDistribution(ratings: ratings)

        #expect(distribution.buckets.count == 10)
        #expect(distribution.buckets.first?.rating == 0.5)
        #expect(distribution.buckets.last?.id == 5)
        #expect(distribution.buckets[8].shows.map(\.showID) == [2, 1])
        #expect(distribution.buckets[1].shows.count == 1)
        #expect(distribution.average == 10.0 / 3)
        #expect(!distribution.isEmpty)
        #expect(RatingDistribution(ratings: []).isEmpty)
    }

    @Test func aMemberIsNamedByDisplayNameThenFirstNameThenUsername() {
        #expect(DataFixtures.member(username: "ada", firstName: "Ada", displayName: "Countess").nameForDisplay == "Countess")
        #expect(DataFixtures.member(username: "ada", firstName: "Ada", displayName: "  ").nameForDisplay == "Ada")
        #expect(DataFixtures.member(username: "ada").nameForDisplay == "ada")
    }
}
