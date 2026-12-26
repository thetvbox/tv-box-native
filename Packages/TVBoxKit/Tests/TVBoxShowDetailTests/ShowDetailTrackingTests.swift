import Foundation
import Testing
import TVBoxData
import TVBoxShowDetail
import TVBoxTestSupport

@MainActor
struct ShowDetailTrackingTests {
    @Test func startingAShowPutsItInContinueWatchingOffTheWatchlistWithAnUndoForBoth() async {
        let harness = ShowDetailHarness()
        harness.watchlist.rows = [DataFixtures.watchlistItem(user: harness.user.id, show: ShowDetailHarness.showID)]
        harness.dropped.rows = [DataFixtures.dropped(user: harness.user.id, show: ShowDetailHarness.showID)]
        let model = await harness.loadedModel()
        #expect(model.startOffer == .startWatching)

        await model.startWatching()

        #expect(harness.started.upserted.first?.showTotalEpisodes == 5)
        #expect(model.startOffer == nil)
        #expect(model.tracking.isNowWatching)
        #expect(!model.isOnWatchlist)
        #expect(harness.library.undo.current?.message == "Added Severance to Continue Watching")

        await harness.library.undo.perform()
        #expect(model.startOffer == .startWatching)
        #expect(model.isOnWatchlist)
        #expect(model.tracking.isDropped)
    }

    @Test func aShowTakenOffContinueWatchingUnwatchedCanBeStartedAgain() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        await model.startWatching()
        await model.toggleNowWatching()
        #expect(model.startOffer == .startWatching)

        await model.startWatching()

        #expect(model.tracking.isNowWatching)
    }

    @Test func hidingFromNowWatchingOffersAnUndoAndPuttingBackNeedsNone() async {
        let harness = ShowDetailHarness()
        harness.watch(season: 1, episode: 1)
        let model = await harness.loadedModel()

        await model.toggleNowWatching()
        #expect(model.tracking.isDismissed)
        #expect(harness.library.undo.current?.message == "Removed from Continue Watching")

        harness.library.undo.dismiss()
        await model.toggleNowWatching()
        #expect(!model.tracking.isDismissed)
        #expect(harness.library.undo.current == nil)
    }

    @Test func aFailedStartSaysWhyAndChangesNothing() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        harness.started.failure = TestError()

        await model.startWatching()

        #expect(!model.tracking.isStarted)
        #expect(model.errorMessage != nil)
    }

    @Test func theWatchlistTogglesWithAnUndoOnRemoval() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()

        await model.toggleWatchlist()
        #expect(model.isOnWatchlist)

        await model.toggleWatchlist()
        #expect(!model.isOnWatchlist)
        #expect(harness.library.undo.current?.message == "Removed from Watchlist")
    }

    @Test func droppingOffersAnUndoAndPickingUpDoesNot() async {
        let harness = ShowDetailHarness()
        harness.watch(season: 1, episode: 1)
        let model = await harness.loadedModel()

        await model.toggleDropped()
        #expect(model.tracking.isDropped)
        #expect(harness.library.undo.current?.message == "Dropped Severance")

        harness.library.undo.dismiss()
        await model.toggleDropped()
        #expect(!model.tracking.isDropped)
        #expect(harness.library.undo.current == nil)
    }

    @Test func ratingTheShowCountsInTheGroupAverageAndClearingOffersAnUndo() async {
        let harness = ShowDetailHarness()
        harness.ratings.rows = [DataFixtures.showRating(user: DataFixtures.otherUserID, show: ShowDetailHarness.showID, rating: 3)]
        let model = await harness.loadedModel()

        await model.rate(5)
        #expect(model.myRating == 5)
        #expect(model.groupRating?.average == 4)
        #expect(model.groupRating?.count == 2)

        await model.rate(nil)
        #expect(model.myRating == nil)
        #expect(harness.library.undo.current?.message == "Rating removed")
    }

    @Test func aSeasonRatingSavesClearsAndComesBackWhenSavingFails() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()

        await model.rateSeason(1, rating: 4.5)
        #expect(model.seasonRatings[1]?.rating == 4.5)
        #expect(harness.seasonRatings.upserted.first?.seasonName == "Season 1")

        harness.seasonRatings.failure = TestError()
        await model.rateSeason(1, rating: nil)
        #expect(model.seasonRatings[1]?.rating == 4.5)
        #expect(model.errorMessage != nil)

        harness.seasonRatings.failure = nil
        await model.rateSeason(1, rating: nil)
        #expect(model.seasonRatings[1] == nil)
        #expect(harness.seasonRatings.deleted == [1])
    }
}
