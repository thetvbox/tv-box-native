import Foundation
import Testing
import TVBoxData
import TVBoxShowDetail
import TVBoxTestSupport

@MainActor
struct ShowDetailPartwayTests {
    private func startedModel(_ harness: ShowDetailHarness) async -> ShowDetailModel {
        let model = await harness.loadedModel()
        await model.startWatching()
        return model
    }

    @Test func itsOfferedOnlyWhileAStartedShowHasNothingMarked() async {
        let harness = ShowDetailHarness()
        #expect(!harness.model().mayBePartway)
        let model = await harness.loadedModel()
        #expect(!model.mayBePartway)
        await model.startWatching()
        #expect(model.mayBePartway)
        await model.markWatched(ShowDetailHarness.seasonOne.episodes[0], on: .now)
        #expect(!model.mayBePartway)
    }

    @Test func aShowWithOneEpisodeOutHasNowhereToSkipTo() async {
        let harness = ShowDetailHarness()
        harness.tmdb.configure { answers in
            answers.details[ShowDetailHarness.showID] = TmdbFixtures.showDetail(
                id: ShowDetailHarness.showID, name: "Severance", seasons: [TmdbFixtures.seasonSummary(number: 1, episodes: 2)], episodes: 2
            )
            answers.seasons[ShowDetailHarness.showID] = [1: TmdbFixtures.seasonDetail(season: 1, episodes: [
                TmdbFixtures.episode(season: 1, number: 1, airDate: "2026-05-01"),
                TmdbFixtures.episode(season: 1, number: 2, airDate: "2027-05-01")
            ])]
        }
        let model = await startedModel(harness)
        #expect(model.seasonsOut == [1])
        #expect(!model.mayBePartway)
    }

    @Test func onlyWhatsOutCanBeChosen() async {
        let model = await startedModel(ShowDetailHarness())
        #expect(model.seasonsOut == [1, 2])
        #expect(model.episodesOut(inSeason: 2) == nil)
        await model.readEpisodes(ofSeason: 2)
        #expect(model.episodesOut(inSeason: 2)?.map(\.episodeNumber) == [1])
        #expect(model.selectedSeason == 1, "reading a season doesn't turn the page to it")
    }

    @Test func choosingAnEpisodeMarksEverythingBeforeItUndatedWithOneUndo() async {
        let harness = ShowDetailHarness()
        let model = await startedModel(harness)
        let next = EpisodeKey(season: 2, episode: 1)
        #expect(model.unwatchedCount(before: next) == 3)
        #expect(model.unwatchedCount(before: EpisodeKey(season: 1, episode: 1)) == 0)

        #expect(await model.markWatched(before: next))

        #expect(model.watchedKeys == Set((1...3).map { EpisodeKey(season: 1, episode: $0) }))
        #expect(!harness.watched.episodes.contains { !$0.watchedAtUnknown })
        #expect(model.selectedSeason == 2)
        #expect(model.nextUp?.key == next)
        #expect(model.unwatchedCount(before: next) == 0)
        #expect(harness.library.undo.current?.message == "Marked 3 episodes watched")
        await harness.library.undo.perform()
        #expect(model.watchedKeys.isEmpty)
        #expect(model.tracking.isNowWatching)
    }

    @Test func whatsAlreadyMarkedKeepsItsDayAndIsntCounted() async {
        let harness = ShowDetailHarness()
        harness.watch(season: 1, episode: 1)
        let model = await harness.loadedModel()
        #expect(model.unwatchedCount(before: EpisodeKey(season: 2, episode: 1)) == 2)
        #expect(await model.markWatched(before: EpisodeKey(season: 1, episode: 3)))
        #expect(model.watches[EpisodeKey(season: 1, episode: 1)]?.watchedAtUnknown == false)
        #expect(model.watches[EpisodeKey(season: 1, episode: 2)]?.watchedAtUnknown == true)
    }

    @Test func havingSeenEverythingMarksAllThatsOut() async {
        let model = await startedModel(ShowDetailHarness())
        #expect(await model.markAllCaughtUp())
        #expect(model.watchedKeys.count == 4)
        #expect(!model.watches.values.contains { !$0.watchedAtUnknown })
    }

    @Test func aSeasonThatDoesntLoadSaysWhyAndMarksNothing() async {
        let harness = ShowDetailHarness()
        let model = await startedModel(harness)
        harness.tmdb.configure { $0.seasons = [:] }
        await model.readEpisodes(ofSeason: 2)
        #expect(model.readingError(ofSeason: 2) != nil)
        #expect(await !model.markWatched(before: EpisodeKey(season: 2, episode: 1)))
        #expect(model.errorMessage == "Couldn't load every season's episodes. Try again.")
        #expect(model.watchedKeys.isEmpty)
        #expect(await !model.markAllCaughtUp())
    }

    @Test func aFailedSaveLeavesTheChoiceOpen() async {
        let harness = ShowDetailHarness()
        let model = await startedModel(harness)
        harness.watched.failure = TestError()
        #expect(await !model.markWatched(before: EpisodeKey(season: 1, episode: 2)))
        #expect(model.errorMessage != nil)
        #expect(model.watchedKeys.isEmpty)
    }
}
