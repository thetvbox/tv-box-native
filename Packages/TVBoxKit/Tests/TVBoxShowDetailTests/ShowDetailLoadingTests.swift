import Foundation
import Testing
import TVBoxData
import TVBoxShowDetail
import TVBoxTestSupport

@MainActor
struct ShowDetailLoadingTests {
    @Test func loadingOpensOnTheSeasonInProgressWithEverythingAroundIt() async throws {
        let scores = ExternalRatings(imdbRating: 8.7, rottenTomatoesScore: 97)
        let harness = ShowDetailHarness(corrections: [EpisodeKey(season: 2, episode: 1): "2025-01-18"], scores: scores)
        for episode in 1...3 { harness.watch(season: 1, episode: episode) }
        let other = DataFixtures.otherUserID
        harness.ratings.rows = [DataFixtures.showRating(user: other, show: ShowDetailHarness.showID, rating: 3)]
        harness.seasonRatings.ratings = [
            DataFixtures.seasonRating(user: harness.user.id, show: ShowDetailHarness.showID, season: 1, rating: 4.5),
            DataFixtures.seasonRating(user: other, show: ShowDetailHarness.showID, season: 2, rating: 2)
        ]
        harness.lists.lists = [ShowListSummary(list: DataFixtures.list(user: harness.user.id), itemCount: 2)]

        let model = await harness.loadedModel()

        #expect(model.phase == .loaded)
        #expect(model.show?.name == "Severance")
        #expect(model.selectedSeason == 2)
        #expect(model.selectedSeasonDetail?.episodes.count == 2)
        #expect(model.realSeasons.map(\.seasonNumber) == [1, 2])
        #expect(model.externalRatings == scores)
        #expect(model.correctedAirDates == [
            EpisodeKey(season: 2, episode: 1): "2025-01-18", EpisodeKey(season: 2, episode: 2): "2027-01-25"
        ])
        #expect(model.provider?.name == "Apple TV+")
        #expect(model.streamingOverride == nil)
        #expect(model.groupRating?.average == 3.75)
        #expect(model.groupRating?.count == 2)
        #expect(model.seasonRatings.keys.sorted() == [1])
        #expect(model.lists.count == 1)
        #expect(model.progress?.currentSeasonNumber == 2)
        #expect(model.watchedKeys.count == 3)
        #expect(try #require(model.shareURL).absoluteString.hasSuffix("/show/7"))
    }

    @Test func aCancelledLoadStartsOverNextTimeRatherThanFailing() async {
        let harness = ShowDetailHarness()
        harness.tmdb.configure { $0.thrown = CancellationError() }
        let model = harness.model()

        await model.load()

        #expect(model.phase == .idle)
        #expect(model.loadError == nil)
    }

    @Test func aCancelledSeasonLoadLeavesNoError() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        harness.tmdb.configure { $0.thrown = URLError(.cancelled) }

        await model.selectSeason(2)

        #expect(model.seasonError == nil)
        #expect(model.seasonDetails[2] == nil)
    }

    @Test func aShowThatFailsToLoadSaysWhy() async {
        let harness = ShowDetailHarness()
        harness.tmdb.configure { $0.failure = .notFound }

        let model = await harness.loadedModel()

        #expect(model.phase == .failed)
        #expect(model.loadError != nil)
        #expect(model.show == nil)
        #expect(model.selectedSeason == nil)
    }

    @Test func aShowWithNothingWatchedOpensOnItsFirstSeason() async {
        let model = await ShowDetailHarness().loadedModel()

        #expect(model.selectedSeason == 1)
        #expect(model.groupRating == nil)
    }

    @Test func eachSeasonLoadsOnceAndAFailedSeasonSaysWhy() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()

        await model.selectSeason(2)
        await model.selectSeason(1)
        await model.selectSeason(2)
        #expect(harness.tmdb.seasonCalls == [1, 2])

        harness.tmdb.configure { $0.seasons[ShowDetailHarness.showID] = [:] }
        await model.selectSeason(3)
        #expect(model.selectedSeason == 3)
        #expect(model.seasonError != nil)
    }

    @Test func ratingsThatFailToLoadLeaveTheRestOfTheShow() async {
        let harness = ShowDetailHarness()
        harness.seasonRatings.failure = TestError()
        harness.overrides.failure = TestError()

        let model = await harness.loadedModel()

        #expect(model.phase == .loaded)
        #expect(model.seasonRatings.isEmpty)
        #expect(model.streamingOverride == nil)
        #expect(model.partError != nil)
    }

    @Test func progressThatFailsToLoadSaysSoAndLoadsAgainOnRetry() async {
        let harness = ShowDetailHarness()
        harness.watch(season: 1, episode: 1)
        harness.watched.failure = TestError()

        let model = await harness.loadedModel()

        #expect(model.phase == .loaded)
        #expect(model.partError != nil)
        #expect(model.watchedKeys.isEmpty)

        harness.watched.failure = nil
        await model.retryParts()

        #expect(model.partError == nil)
        #expect(model.watchedKeys == [EpisodeKey(season: 1, episode: 1)])
    }

    @Test func aShowThatLoadsWholeHasNoPartError() async {
        let model = await ShowDetailHarness().loadedModel()

        #expect(model.partError == nil)
    }

    @Test func airDatesPreferTVmazeAndUnknownDatesCountAsAired() async throws {
        let harness = ShowDetailHarness(corrections: [EpisodeKey(season: 2, episode: 1): "2025-01-19"])
        for episode in 1...3 { harness.watch(season: 1, episode: episode) }
        let model = await harness.loadedModel()
        let seasonOne = ShowDetailHarness.seasonOne.episodes
        let premiere = try #require(ShowDetailHarness.seasonTwo.episodes.first)

        #expect(model.airDate(of: premiere) == "2025-01-19")
        #expect(model.hasAired(premiere))
        #expect(model.airDate(of: seasonOne[2]) == nil)
        #expect(model.hasAired(seasonOne[2]))
    }

    @Test func aFutureEpisodeHasNotAired() async throws {
        let model = await ShowDetailHarness().loadedModel()
        let finale = try #require(ShowDetailHarness.seasonTwo.episodes.last)

        #expect(!model.hasAired(finale))
    }

    @Test func errorsCanBeDismissed() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        harness.watched.failure = TestError()
        await model.markSeasonWatched(on: .now)
        #expect(model.errorMessage != nil)

        model.dismissError()

        #expect(model.errorMessage == nil)
    }

    @Test func aSplitTvmazeShowsIsRecordedAndTheShowReopensInTheNewNumbering() async {
        let harness = ShowDetailHarness(streamerSeasonSizes: [3, 1, 1])

        let model = await harness.loadedModel()

        #expect(harness.splits.recorded[ShowDetailHarness.showID]?.isEmpty == false)
        #expect(model.realSeasons.map(\.seasonNumber) == [1, 2, 3])
        #expect(model.selectedSeason == 1)
        #expect(model.selectedSeasonDetail?.episodes.count == 3)
    }

    @Test func aSplitThatFailsToRecordLeavesTheShowAsItWas() async {
        let harness = ShowDetailHarness(streamerSeasonSizes: [3, 1, 1])
        harness.splits.failRecording(with: .notFound)

        let model = await harness.loadedModel()

        #expect(model.realSeasons.map(\.seasonNumber) == [1, 2])
        #expect(model.phase == .loaded)
    }

    @Test func ratingsCutShortSayNothingWentWrong() async {
        let harness = ShowDetailHarness()
        harness.ratings.failure = CancellationError()
        harness.seasonRatings.failure = CancellationError()

        let model = await harness.loadedModel()

        #expect(model.groupRatings == GroupRatings())
    }
}
