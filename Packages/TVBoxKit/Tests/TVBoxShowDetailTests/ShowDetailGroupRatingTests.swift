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

    @Test func whoeverRatedOnlySeasonsCountsForTheShowWithTheirAverage() async {
        let harness = ShowDetailHarness()
        let grace = UUID()
        harness.follow(grace)
        harness.ratings.rows = [DataFixtures.showRating(user: grace, show: show, rating: 5)]
        harness.seasonRatings.ratings = [
            DataFixtures.seasonRating(user: harness.user.id, show: show, season: 1, rating: 4),
            DataFixtures.seasonRating(user: DataFixtures.otherUserID, show: show, season: 1, rating: 1),
            DataFixtures.seasonRating(user: DataFixtures.otherUserID, show: show, season: 2, rating: 2)
        ]
        let model = await harness.loadedModel()

        #expect(model.memberRatings().map(\.rating) == [5, 4, 1.5])
        #expect(model.memberRatings().map(\.seasonCount) == [nil, 1, 2])
        #expect(model.groupRating == GroupRating(average: 3.5, count: 3))
    }

    @Test func thePageAsksAboutTheSeasonJustFinishedUntilTheNextIsStartedOrItIsRated() async {
        let harness = ShowDetailHarness()
        for episode in 1...3 { harness.watch(season: 1, episode: episode) }
        let model = await harness.loadedModel()

        #expect(model.ratingAsk == .season(1))
        await model.rateSeason(1, rating: 4)
        #expect(model.ratingAsk == nil)
        await model.rateSeason(1, rating: nil)
        harness.watch(season: 2, episode: 1)
        await harness.library.watched.load(showID: show)
        #expect(model.ratingAsk == nil)
    }

    @Test func thePageAsksAboutTheShowOnceItIsAllWatchedAndOnlyUntilItIsRated() async {
        let harness = ShowDetailHarness()
        #expect(harness.model().ratingAsk == nil)
        for episode in 1...3 { harness.watch(season: 1, episode: episode) }
        for episode in 1...2 { harness.watch(season: 2, episode: episode) }
        let model = await harness.loadedModel()

        #expect(model.ratingAsk == .show)
        await model.rate(4)
        #expect(model.ratingAsk == nil)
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

    @Test func someoneNotFollowedIsNeverNamed() async {
        let harness = ShowDetailHarness()
        harness.ratings.rows = [DataFixtures.showRating(user: UUID(), show: show, rating: 1)]
        harness.seasonRatings.ratings = [DataFixtures.seasonRating(user: UUID(), show: show, season: 1, rating: 1)]
        let model = await harness.loadedModel()

        #expect(model.memberRatings().isEmpty)
        #expect(model.groupRating == nil)
        #expect(model.seasonGroupRating(1) == nil)
    }

    @Test func friendsWhoRatedLeaveOutTheMember() async {
        let harness = ShowDetailHarness()
        harness.ratings.rows = [DataFixtures.showRating(user: DataFixtures.otherUserID, show: show, rating: 3)]
        let model = await harness.loadedModel()
        #expect(harness.model().groupRating?.average == 3, "known from the first frame of a page opened again")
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
