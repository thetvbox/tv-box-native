import Foundation
import Testing
import TVBoxData
import TVBoxShowDetail
import TVBoxTestSupport

@MainActor
struct ShowDetailNextUpTests {
    @Test func aNewShowIsUpNextFromItsFirstEpisode() async {
        let model = await ShowDetailHarness().loadedModel()

        #expect(model.nextUp?.key == EpisodeKey(season: 1, episode: 1))
        guard case let .watch(episode) = model.step else { return #expect(Bool(false), "an episode is out") }
        #expect(episode.key == EpisodeKey(season: 1, episode: 1))
        #expect(model.canMarkSeason)
        #expect(model.selectedSegment?.watched == 0)
        #expect(!model.isUnderWay)

        await model.startWatching()

        #expect(model.isUnderWay, "started, though nothing is watched yet")
    }

    @Test func finishingASeasonReadsTheNextSoItsFirstEpisodeIsThere() async {
        let harness = ShowDetailHarness()
        for episode in 1...2 { harness.watch(season: 1, episode: episode) }
        let model = await harness.loadedModel()
        await model.readSeasonInProgress()
        #expect(harness.tmdb.seasonCalls == [1], "the season on screen is already read")

        await model.markSeasonWatched(on: .now)
        #expect(!model.canMarkSeason)
        #expect(model.step == .loading)
        await model.readSeasonInProgress()

        #expect(model.nextUp?.key == EpisodeKey(season: 2, episode: 1))
        #expect(model.selectedSeason == 1, "the list stays where the member is")
    }

    @Test func nothingIsUpNextWhenOnlyUnairedEpisodesAreLeft() async {
        let harness = ShowDetailHarness()
        for episode in 1...3 { harness.watch(season: 1, episode: episode) }
        harness.watch(season: 2, episode: 1)
        let model = await harness.loadedModel()

        #expect(model.nextUp == nil)
        guard case let .airs(episode, day) = model.step else { return #expect(Bool(false), "the next one has a day") }
        #expect(episode.key == EpisodeKey(season: 2, episode: 2))
        #expect(day.map { $0 > ShowDetailHarness.today } == true)
    }

    @Test func anEpisodeWithNoDayYetIsStillComing() async {
        let harness = ShowDetailHarness()
        for episode in 1...2 { harness.watch(season: 1, episode: episode) }
        let model = await harness.loadedModel()

        guard case let .airs(episode, day) = model.step else { return #expect(Bool(false), "the third has no day") }
        #expect(episode.key == EpisodeKey(season: 1, episode: 3))
        #expect(day == nil)
    }

    @Test func aSeasonThatCannotBeReadSaysSoAndIsReadAgainOnRequest() async {
        let harness = ShowDetailHarness()
        var seasons: [Int: TmdbSeasonDetail]?
        harness.tmdb.configure { answers in
            seasons = answers.seasons[ShowDetailHarness.showID]
            answers.seasons[ShowDetailHarness.showID] = [:]
        }
        let model = await harness.loadedModel()
        #expect(model.step == .unavailable)

        harness.tmdb.configure { $0.seasons[ShowDetailHarness.showID] = seasons }
        await model.readSeasonInProgress()

        #expect(model.step != .unavailable)
    }

    @Test func aShowAllWatchedIsFinishedOnlyOnceItHasEnded() async {
        let harness = ShowDetailHarness()
        for episode in 1...3 { harness.watch(season: 1, episode: episode) }
        for episode in 1...2 { harness.watch(season: 2, episode: episode) }
        #expect(await harness.loadedModel().step == .caughtUp, "another season could come")

        let ended = ShowDetailHarness()
        ended.tmdb.configure { answers in
            answers.details[ShowDetailHarness.showID] = TmdbFixtures.showDetail(
                id: ShowDetailHarness.showID, seasons: [TmdbFixtures.seasonSummary(number: 1, episodes: 3)], episodes: 3, status: "Ended"
            )
        }
        for episode in 1...3 { ended.watch(season: 1, episode: episode) }
        #expect(await ended.loadedModel().step == .finished)
    }

    @Test func aShowWithNothingOutYetIsKeptForLaterRatherThanStarted() async {
        let harness = ShowDetailHarness()
        harness.tmdb.configure { answers in
            answers.seasons[ShowDetailHarness.showID]?[1] = TmdbFixtures.seasonDetail(season: 1, episodes: [
                TmdbFixtures.episode(season: 1, number: 1, airDate: "2030-01-01")
            ])
        }

        #expect(await harness.loadedModel().startOffer == .saveForLater)
    }

    @Test func aShowNotReadYetHasNothingToWatch() {
        #expect(ShowDetailHarness().model().step == .nothingYet)
    }
}
