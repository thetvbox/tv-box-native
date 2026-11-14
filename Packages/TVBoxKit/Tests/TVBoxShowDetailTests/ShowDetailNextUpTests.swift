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
        #expect(await model.goToNextUp() == EpisodeKey(season: 1, episode: 1))
    }

    @Test func goingToNextUpReturnsToTheSeasonInProgress() async {
        let harness = ShowDetailHarness()
        for episode in 1...3 { harness.watch(season: 1, episode: episode) }
        let model = await harness.loadedModel()
        #expect(model.nextUp?.key == EpisodeKey(season: 2, episode: 1))
        await model.selectSeason(1)

        let next = await model.goToNextUp()

        #expect(next == EpisodeKey(season: 2, episode: 1))
        #expect(model.selectedSeason == 2)
    }

    @Test func nothingIsUpNextWhenOnlyUnairedEpisodesAreLeft() async {
        let harness = ShowDetailHarness()
        for episode in 1...3 { harness.watch(season: 1, episode: episode) }
        harness.watch(season: 2, episode: 1)
        let model = await harness.loadedModel()

        #expect(model.nextUp == nil)
        #expect(await model.goToNextUp() == nil)
    }
}
