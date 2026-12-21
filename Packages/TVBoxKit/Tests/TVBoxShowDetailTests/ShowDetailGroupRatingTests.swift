import Foundation
import Testing
import TVBoxData
@testable import TVBoxShowDetail
import TVBoxTestSupport

@MainActor
struct ShowDetailGroupRatingTests {
    private let show = ShowDetailHarness.showID

    @Test func anUnratedShowIsEstimatedFromTheMembersSeasonRatings() async {
        let harness = ShowDetailHarness()
        harness.seasonRatings.ratings = [
            DataFixtures.seasonRating(user: harness.user.id, show: show, season: 1, rating: 4),
            DataFixtures.seasonRating(user: harness.user.id, show: show, season: 2, rating: 3),
            DataFixtures.seasonRating(user: DataFixtures.otherUserID, show: show, season: 1, rating: 1)
        ]
        let model = await harness.loadedModel()

        #expect(model.estimatedRating == EstimatedRating(average: 3.5, seasonCount: 2))

        await model.rate(4.5)
        #expect(model.estimatedRating == nil)
    }

    @Test func nothingIsEstimatedWithoutARatedSeason() async {
        let model = await ShowDetailHarness().loadedModel()
        #expect(model.estimatedRating == nil)
    }

    @Test func eachSeasonAveragesTheGroupWithTheMembersRatingAsItIsNow() async {
        let harness = ShowDetailHarness()
        harness.seasonRatings.ratings = [
            DataFixtures.seasonRating(user: DataFixtures.otherUserID, show: show, season: 1, rating: 2),
            DataFixtures.seasonRating(user: DataFixtures.otherUserID, show: show, season: 2, rating: 5)
        ]
        let model = await harness.loadedModel()

        #expect(model.seasonGroupRating(1) == GroupRating(average: 2, count: 1))
        await model.rateSeason(1, rating: 4)
        #expect(model.seasonGroupRating(1) == GroupRating(average: 3, count: 2))
        #expect(model.seasonGroupRating(2)?.average == 5)
        #expect(model.seasonGroupRating(3) == nil)
    }

    @Test func whoRatedTheShowListsTheHighestFirstWithTheMembersOwnMarked() async {
        let harness = ShowDetailHarness()
        harness.ratings.rows = [DataFixtures.showRating(user: DataFixtures.otherUserID, show: show, rating: 3)]
        let model = await harness.loadedModel()
        await model.rate(4.5)

        let ratings = model.memberRatings()
        #expect(ratings.map(\.rating) == [4.5, 3])
        #expect(ratings.map(\.isYou) == [true, false])
        #expect(ratings.first?.username == harness.user.username)
        #expect(ratings.last?.username == "ada")
    }

    @Test func friendsWhoRatedLeaveOutTheMember() async {
        let harness = ShowDetailHarness()
        harness.ratings.rows = [DataFixtures.showRating(user: DataFixtures.otherUserID, show: show, rating: 3)]
        let model = await harness.loadedModel()
        #expect(model.scoresSettled)
        #expect(harness.model().scoresSettled == false)
        await model.rate(5)

        #expect(model.friendRatings.map(\.username) == ["ada"])
    }

    @Test func whoRatedASeasonListsOnlyThatSeasonAndBreaksTiesByName() async {
        let harness = ShowDetailHarness()
        harness.seasonRatings.ratings = [
            DataFixtures.seasonRating(user: DataFixtures.otherUserID, show: show, season: 1, rating: 4),
            DataFixtures.seasonRating(user: DataFixtures.otherUserID, show: show, season: 2, rating: 1)
        ]
        let model = await harness.loadedModel()
        await model.rateSeason(1, rating: 4)

        let ratings = model.memberRatings(season: 1)
        #expect(ratings.map(\.rating) == [4, 4])
        #expect(ratings.map(\.username) == ["ada", harness.user.username])
        #expect(model.memberRatings(season: 3).isEmpty)
    }
}
