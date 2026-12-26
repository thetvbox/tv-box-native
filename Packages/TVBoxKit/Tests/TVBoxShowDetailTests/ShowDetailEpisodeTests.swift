import Foundation
import Testing
import TVBoxData
import TVBoxShowDetail
import TVBoxTestSupport

@MainActor
struct ShowDetailEpisodeTests {
    private let firstEpisode = ShowDetailHarness.seasonOne.episodes[0]

    @Test func togglingMarksAnEpisodeWatchedNowThenUnmarksIt() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()

        await model.toggleWatched(firstEpisode)
        #expect(model.watchedKeys == [firstEpisode.key])
        #expect(harness.watched.upserted.last?.first?.watchedAt == ShowDetailHarness.today)

        await model.toggleWatched(firstEpisode)
        #expect(model.watchedKeys.isEmpty)
        #expect(harness.watched.deleted.last == [firstEpisode.key])
        #expect(harness.library.undo.current?.message == "Unmarked S1, E1")

        await harness.library.undo.perform()
        #expect(model.watchedKeys == [firstEpisode.key])
        #expect(harness.watched.upserted.last?.first?.watchedAt == ShowDetailHarness.today)
    }

    @Test func bulkMarksKeepTheDaysAlreadyNotedAndSkipWhatIsAlreadyWatched() async {
        let harness = ShowDetailHarness()
        let noted = DataFixtures.date("2024-01-05T12:00:00Z")
        harness.watched.episodes = [
            DataFixtures.episode(user: harness.user.id, show: ShowDetailHarness.showID, season: 1, episode: 1, at: "2024-01-05T12:00:00Z")
        ]
        let model = await harness.loadedModel()
        await model.selectSeason(1)

        await model.markSeasonWatched(on: .unknown)
        #expect(harness.watched.upserted.last?.map(\.episodeNumber) == [2, 3])
        #expect(harness.library.undo.current?.message == "Marked 2 episodes watched")
        #expect(model.watches[firstEpisode.key]?.watchedAt == noted)

        await model.markAllWatched(on: .unknown)
        #expect(harness.watched.upserted.last?.map(\.key) == [EpisodeKey(season: 2, episode: 1)])
        #expect(model.watches[firstEpisode.key]?.watchedAtUnknown == false)
    }

    @Test func aBulkMarkWithNothingNewLeftChangesNothingAndSaysNothing() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        await model.selectSeason(1)
        await model.markSeasonWatched(on: .now)
        let saves = harness.watched.upserted.count

        await model.markSeasonWatched(on: .now)

        #expect(harness.watched.upserted.count == saves)
        #expect(model.errorMessage == nil)
    }

    @Test func onlySavedMarksAndTogglesCountForTheHaptic() async {
        let harness = ShowDetailHarness()
        harness.watch(season: 1, episode: 2)
        let model = await harness.loadedModel()
        #expect(model.savedMarks == 0)
        #expect(model.savedToggles == 0)

        await model.toggleWatched(firstEpisode)
        await model.toggleWatchlist()
        #expect(model.savedMarks == 1)
        #expect(model.savedToggles == 1)

        harness.watched.failure = TestError()
        await model.toggleWatched(ShowDetailHarness.seasonOne.episodes[2])
        #expect(model.savedMarks == 1)
    }

    @Test func markingUpToAnEpisodeIsOfferedOnlyWhenItWouldMarkSomething() async {
        let harness = ShowDetailHarness()
        harness.watch(season: 1, episode: 1)
        harness.watch(season: 1, episode: 2)
        let model = await harness.loadedModel()
        await model.selectSeason(1)

        #expect(!model.canMarkWatchedUpTo(ShowDetailHarness.seasonOne.episodes[1]))
        #expect(model.canMarkWatchedUpTo(ShowDetailHarness.seasonOne.episodes[2]))
    }

    @Test func newProgressTakesTheShowOffTheWatchlistAndOutOfHiddenAndDropped() async {
        let harness = ShowDetailHarness()
        let id = ShowDetailHarness.showID
        harness.watchlist.rows = [DataFixtures.watchlistItem(user: harness.user.id, show: id)]
        harness.dismissed.rows = [DataFixtures.dismissed(user: harness.user.id, show: id)]
        harness.dropped.rows = [DataFixtures.dropped(user: harness.user.id, show: id)]
        let model = await harness.loadedModel()

        await model.toggleWatched(firstEpisode)

        #expect(!model.isOnWatchlist)
        #expect(!model.tracking.isDismissed)
        #expect(!model.tracking.isDropped)
        #expect(model.tracking.isNowWatching)
    }

    @Test func anEpisodeCanBeLoggedOnADayOrWithTheDayUnknown() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        let day = DataFixtures.date("2024-03-02T00:00:00Z")

        await model.markWatched(firstEpisode, on: .on(day))
        #expect(harness.watched.upserted.last?.first?.watchedAt == day)

        await model.markWatched(ShowDetailHarness.seasonOne.episodes[1], on: .unknown)
        #expect(harness.watched.upserted.last?.first?.watchedAtUnknown == true)
    }

    @Test func markingUpToAnEpisodeFillsInTheUnwatchedOnesBeforeIt() async {
        let harness = ShowDetailHarness()
        harness.watch(season: 1, episode: 1)
        let model = await harness.loadedModel()

        await model.markWatchedUpTo(ShowDetailHarness.seasonOne.episodes[2])

        #expect(harness.watched.upserted.last?.map(\.episodeNumber) == [2, 3])
        #expect(harness.library.undo.current?.message == "Marked 2 episodes watched")
    }

    @Test func markingASeasonSkipsWhatHasNotAiredAndSaysWhenNothingHas() async {
        let harness = ShowDetailHarness()
        harness.tmdb.configure {
            $0.seasons[ShowDetailHarness.showID]?[2] = TmdbFixtures.seasonDetail(season: 2, episodes: [
                TmdbFixtures.episode(season: 2, number: 1, airDate: "2027-01-17")
            ])
        }
        let model = await harness.loadedModel()

        await model.markSeasonWatched(on: .now)
        #expect(harness.watched.upserted.last?.count == 3)

        await model.selectSeason(2)
        await model.markSeasonWatched(on: .now)
        #expect(model.errorMessage == "Nothing's aired yet, so there's nothing to mark watched.")
    }

    @Test func unmarkingASeasonOffersToMarkItAgain() async {
        let harness = ShowDetailHarness()
        harness.watch(season: 1, episode: 1)
        harness.watch(season: 1, episode: 2)
        harness.watch(season: 2, episode: 1)
        let model = await harness.loadedModel()
        await model.selectSeason(1)

        await model.unmarkSeason()

        #expect(model.watchedKeys == [EpisodeKey(season: 2, episode: 1)])
        #expect(harness.library.undo.current?.message == "Unmarked 2 episodes")
        await harness.library.undo.perform()
        #expect(model.watchedKeys.count == 3)
    }

    @Test func markingEverythingLoadsEverySeasonAndMarksWhatHasAired() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()

        await model.markAllWatched(on: .unknown)

        #expect(model.watchedKeys.count == 4)
        #expect(model.seasonDetails.keys.sorted() == [1, 2])
        #expect(harness.library.undo.current?.message == "Marked 4 episodes watched")
    }

    @Test func markingEverythingLeavesOutUndatedEpisodesAfterTheLastOneThatAired() async {
        let harness = ShowDetailHarness()
        let announced = TmdbFixtures.seasonDetail(season: 2, episodes: [
            TmdbFixtures.episode(season: 2, number: 1, airDate: "2025-01-17"),
            TmdbFixtures.episode(season: 2, number: 2, airDate: "2027-01-24"),
            TmdbFixtures.episode(season: 2, number: 3, airDate: nil)
        ])
        harness.tmdb.configure { $0.seasons[ShowDetailHarness.showID]?[2] = announced }
        let model = await harness.loadedModel()

        await model.markAllWatched(on: .unknown)

        #expect(!model.watchedKeys.contains(EpisodeKey(season: 2, episode: 3)))
        #expect(model.watchedKeys.contains(EpisodeKey(season: 1, episode: 3)))
        #expect(model.watchedKeys.count == 4)
    }

    @Test func aShowWithNoDatesAtAllMarksEveryEpisode() async {
        let harness = ShowDetailHarness()
        let undated = TmdbFixtures.seasonDetail(season: 2, episodes: [
            TmdbFixtures.episode(season: 2, number: 1, airDate: nil),
            TmdbFixtures.episode(season: 2, number: 2, airDate: nil)
        ])
        harness.tmdb.configure { answers in
            answers.details[ShowDetailHarness.showID] = TmdbFixtures.showDetail(
                id: ShowDetailHarness.showID,
                seasons: [TmdbFixtures.seasonSummary(number: 1, episodes: 3), TmdbFixtures.seasonSummary(number: 2, episodes: 2)],
                episodes: 5
            )
            answers.seasons[ShowDetailHarness.showID]?[2] = undated
        }
        let model = await harness.loadedModel()
        await model.selectSeason(2)

        await model.markSeasonWatched(on: .now)

        #expect(harness.watched.upserted.last?.count == 2)
    }

    @Test func aSeasonAnnouncedWithNoDatesYetIsNotMarked() async {
        let harness = ShowDetailHarness()
        harness.tmdb.configure { answers in
            answers.seasons[ShowDetailHarness.showID]?[2] = TmdbFixtures.seasonDetail(season: 2, episodes: [
                TmdbFixtures.episode(season: 2, number: 1, airDate: nil)
            ])
        }
        let model = await harness.loadedModel()
        await model.selectSeason(2)

        #expect(!model.canMarkSeason)
    }

    @Test func markingEverythingWhenASeasonWontLoadChangesNothing() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        harness.tmdb.configure { $0.seasons[ShowDetailHarness.showID]?[2] = nil }

        await model.markAllWatched(on: .now)

        #expect(model.watchedKeys.isEmpty)
        #expect(model.errorMessage == "Couldn't load every season's episodes. Try again.")
    }

    @Test func aFailedMarkSaysWhy() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        harness.watched.failure = TestError()

        await model.toggleWatched(firstEpisode)

        #expect(model.watchedKeys.isEmpty)
        #expect(model.errorMessage != nil)
    }

    @Test func nothingHappensBeforeTheShowLoadsOrWithoutASeason() async {
        let harness = ShowDetailHarness()
        let model = harness.model()

        await model.toggleWatched(firstEpisode)
        await model.unmarkSeason()
        await model.toggleNowWatching()
        await model.toggleWatchlist()
        await model.toggleDropped()
        await model.rate(4)
        await model.rateSeason(1, rating: 4)
        await model.logRewatch(on: ShowDetailHarness.today)
        await model.toggleList(ShowListSummary(list: DataFixtures.list(user: harness.user.id), itemCount: 0))

        #expect(harness.watched.upserted.isEmpty)
        #expect(harness.watched.deleted.isEmpty)
        #expect(harness.started.upserted.isEmpty)
        #expect(harness.watchlist.upserted.isEmpty)
        #expect(harness.dropped.upserted.isEmpty)
        #expect(harness.ratings.upserted.isEmpty)
        #expect(harness.seasonRatings.upserted.isEmpty)
        #expect(harness.rewatches.inserted.isEmpty)
        #expect(harness.lists.addedShows.isEmpty)
        #expect(model.errorMessage == nil)
    }
}
