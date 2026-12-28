import Foundation
import Testing
import TVBoxData
import TVBoxHome
import TVBoxTestSupport

@MainActor
struct HomeRestoreTests {
    private let harness = HomeHarness()

    @Test func aHomeKeptFromLastLaunchShowsAtOnceAndKeepsShowingWhenTheServerFails() async {
        var kept = LibrarySnapshot()
        kept.started = [DataFixtures.started(show: HomeHarness.shogun, name: "Shōgun", at: "2026-03-01T00:00:00Z")]
        harness.library.restore(kept)
        harness.started.failure = TestError()
        let model = harness.model()

        await model.load()

        #expect(model.phase == .loaded, "kept rows show even though the read failed")
        #expect(model.cards.map(\.id).contains(HomeHarness.shogun))
    }

    @Test func keptShowsWaitToBePlacedTogetherUntilTheFirstFullRead() async {
        var kept = LibrarySnapshot()
        kept.started = [DataFixtures.started(show: HomeHarness.shogun, name: "Shōgun", at: "2026-03-01T00:00:00Z")]
        harness.library.restore(kept)
        let model = harness.model()

        #expect(model.isSettling, "a kept show has no next episode yet, so it isn't placed")
        await model.load()
        #expect(!model.isSettling)
        #expect(model.hasEnriched)
    }

    @Test func aReadBeforeAnyShowArrivesDoesntCountAsPlacingThem() async {
        let model = harness.model()

        await model.enrich()

        #expect(!model.hasEnriched)
    }

    @Test func aHomeWithNothingKeptWaitsForItsFirstRead() async {
        harness.started.failure = TestError()
        let model = harness.model()

        await model.load()

        #expect(model.phase == .failed)
    }

    @Test func everyShowsEpisodesAreReadInOneRequest() async {
        _ = await harness.loadedModel()

        #expect(harness.watched.batches.map(Set.init) == [[HomeHarness.severance, HomeHarness.bear, HomeHarness.shogun]])
    }

    @Test func readsAskedForAtOnceNeverAskTheServicesTwice() async {
        let model = await harness.loadedModel()
        let (batches, seasons) = (harness.watched.batches.count, harness.tmdb.seasonCalls.count)

        async let first: Void = model.enrich()
        async let second: Void = model.enrich()
        _ = await (first, second)

        #expect(harness.watched.batches.count == batches)
        #expect(harness.tmdb.seasonCalls.count == seasons)
    }

    @Test func aRefreshReadsTheEpisodesOfShowsAlreadyThereAgain() async {
        let model = await harness.loadedModel()
        harness.watch(HomeHarness.bear, "The Bear", season: 1, episode: 2, at: "2026-06-01T09:00:00Z")
        harness.summarize()

        await model.refresh()

        #expect(harness.watched.batches.count == 2)
        #expect(model.cards.first { $0.id == HomeHarness.bear }?.readyEpisode?.seasonNumber == 2)
    }

    @Test func homeIsWorkedOutAgainWhenTheDayChanges() async {
        let model = await harness.loadedModel()
        await model.markNextWatched(showID: HomeHarness.severance)
        #expect(!model.sections.upcoming.isEmpty)

        harness.clock.advance(by: Self.month)

        #expect(model.sections.upcoming.isEmpty, "the episode has aired by then")
    }

    private static let month: TimeInterval = 2_592_000

    @Test func titleArtIsReadAheadForShowsInProgress() async {
        let logo = TmdbLogo(filePath: "/bear.png", aspectRatio: 2.0)
        harness.tmdb.configure { $0.logos[HomeHarness.bear] = logo }

        #expect(await harness.loadedModel().readTitleLogos() == [logo])
    }

    @Test func scoresAndRatingsAreReadAheadForShowsInProgressAndSavedOnes() async {
        harness.watchlist.rows = [DataFixtures.watchlistItem(show: 70, name: "Slow Horses")]
        harness.tmdb.configure { $0.details[70] = TmdbFixtures.showDetail(id: 70, name: "Slow Horses") }
        harness.ratings.rows = [DataFixtures.showRating(show: HomeHarness.bear)]

        await harness.loadedModel().readScoresAhead()

        for show in [HomeHarness.severance, HomeHarness.bear, 70] {
            #expect(harness.scores.known(showID: show)?.imdbRating == 8)
            #expect(harness.groupRatings.known(showID: show) != nil)
        }
        #expect(harness.groupRatings.known(showID: HomeHarness.bear)?.shows.count == 1)
    }
}
