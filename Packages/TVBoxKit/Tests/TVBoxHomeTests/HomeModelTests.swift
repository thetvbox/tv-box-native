import Foundation
import Testing
import TVBoxData
import TVBoxHome
import TVBoxTestSupport

@MainActor
struct HomeModelTests {
    private let harness = HomeHarness()

    @Test func loadingBuildsACardPerShowInProgressMostRecentFirst() async {
        let model = await harness.loadedModel()

        #expect(model.phase == .loaded)
        #expect(model.cards.map(\.id) == [HomeHarness.severance, HomeHarness.bear, HomeHarness.shogun])
        let severance = model.cards[0]
        #expect(severance.news == .season)
        #expect(severance.readyEpisode?.seasonNumber == 2)
        #expect(severance.progress?.currentSeasonNumber == 2)
        #expect(severance.provider?.name == "Apple TV+")
        #expect(severance.name == "Severance")
        let bear = model.cards[1]
        #expect(bear.news == nil)
        #expect(bear.readyEpisode?.episodeNumber == 2)
        #expect(bear.provider == nil)
    }

    @Test func aShowJustStartedMayBePartwayThroughAndOneUnderWayIsnt() async {
        harness.watched.episodes.removeAll { $0.showID == HomeHarness.bear }
        harness.summarize()
        harness.started.rows = [DataFixtures.started(show: HomeHarness.bear, name: "The Bear", at: "2026-05-31T00:00:00Z")]
        let model = await harness.loadedModel()
        #expect(model.cards.first { $0.id == HomeHarness.bear }?.mayBePartway == true)
        #expect(model.cards.first { $0.id == HomeHarness.severance }?.mayBePartway == false)
    }

    @Test func aShowTmdbCantFindKeepsItsNameAndPosterAndSaysSo() async {
        let model = await harness.loadedModel()
        let shogun = model.cards[2]

        #expect(shogun.failedToLoad)
        #expect(shogun.status == nil)
        #expect(shogun.name == "Shōgun")
        #expect(shogun.posterPath == "/poster.jpg")
        #expect(shogun.news == nil)
    }

    @Test func continueWatchingLeadsWithTheMostRecentShowWithAnEpisodeOut() async {
        let model = await harness.loadedModel()
        #expect(model.sections.continueWatching.first?.id == HomeHarness.severance)
    }

    @Test func eachShowInProgressIsWaitingToBeWatchedOnItsWayOrCaughtUp() async {
        let model = await harness.loadedModel()
        let watching = Set(model.sections.continueWatching.map(\.id))
        let waiting = Set(model.sections.waiting.map(\.id))
        let upcoming = Set(model.sections.upcoming.map(\.showID))

        #expect(watching.union(waiting).union(upcoming) == Set(model.cards.map(\.id)))
        #expect(watching.isDisjoint(with: waiting))
        #expect(upcoming.isDisjoint(with: waiting))
    }

    @Test func anEpisodeAfterTheOneWaitingIsUpcomingOnceItsWithinTwoWeeks() async {
        let model = await harness.loadedModel()
        #expect(model.sections.upcoming.isEmpty)

        harness.clock.move(to: DataFixtures.date("2026-06-06T12:00:00Z"))

        #expect(model.sections.upcoming.map(\.showID) == [HomeHarness.severance])
        let airing = model.sections.upcoming.first
        #expect(airing?.episode.episodeNumber == 2)
        #expect(airing?.showName == "Severance")
        #expect(airing?.id == HomeHarness.severance)
        #expect(airing?.day == DataFixtures.date("2026-06-20T00:00:00Z"))
    }

    @Test func anEpisodeWithNothingWaitingBeforeItIsUpcomingHoweverFarOff() async {
        let model = await harness.loadedModel()
        await model.markNextWatched(showID: HomeHarness.severance)
        #expect(model.sections.upcoming.map(\.episode.episodeNumber) == [2])
    }

    @Test func markingTheWaitingEpisodeMovesTheCardOnWithAnUndo() async {
        let model = await harness.loadedModel()

        await model.markNextWatched(showID: HomeHarness.severance)

        #expect(model.markedCount == 1)
        #expect(model.cards[0].status == .airs(HomeHarness.severanceTwo.episodes[1], on: DataFixtures.date("2026-06-20T00:00:00Z")))
        #expect(model.sections.continueWatching.first?.id == HomeHarness.bear)
        #expect(model.undo.current?.message == "Marked Severance S2 E1 watched")
        #expect(harness.watched.upserted.last?.first?.watchedAt == HomeHarness.today)

        await model.undo.perform()
        #expect(model.cards[0].readyEpisode?.episodeNumber == 1)
    }

    @Test func aSecondTapWhileTheFirstSavesMarksNothingMore() async {
        let model = await harness.loadedModel()
        harness.watched.yieldsBeforeSaving = true

        async let first = model.markNextWatched(showID: HomeHarness.severance)
        async let second = model.markNextWatched(showID: HomeHarness.severance)
        _ = await (first, second)

        #expect(model.markedCount == 1)
        #expect(harness.watched.upserted.count == 1)
    }

    @Test func finishingASeasonReadsTheNextOne() async {
        let model = await harness.loadedModel()

        await model.markNextWatched(showID: HomeHarness.bear, on: .unknown)

        let bear = model.cards.first { $0.id == HomeHarness.bear }
        #expect(bear?.readyEpisode?.seasonNumber == 2)
        #expect(harness.watched.upserted.last?.first?.watchedAtUnknown == true)
        #expect(harness.tmdb.seasonCalls.count { $0 == 2 } == 2)
    }

    @Test func markingAShowWithNothingWaitingDoesNothing() async {
        let model = await harness.loadedModel()

        await model.markNextWatched(showID: HomeHarness.shogun)

        #expect(model.markedCount == 0)
        #expect(harness.watched.upserted.isEmpty)
    }

    @Test func aMarkThatDoesntSaveSaysSo() async {
        let model = await harness.loadedModel()
        harness.watched.failure = TestError()

        await model.markNextWatched(showID: HomeHarness.severance)

        #expect(model.saveError == DataError.message(for: TestError()))
        #expect(model.markedCount == 0)
        model.dismissSaveError()
        #expect(model.saveError == nil)
    }

    @Test func hidingTakesTheShowOutOfNowWatchingWithAnUndo() async {
        let model = await harness.loadedModel()

        await model.hide(showID: HomeHarness.bear)
        #expect(!model.cards.contains { $0.id == HomeHarness.bear })
        #expect(model.undo.current?.message == "Removed from Continue Watching")

        await model.undo.perform()
        #expect(model.cards.contains { $0.id == HomeHarness.bear })
    }

    @Test func aHideThatDoesntSaveSaysSo() async {
        let model = await harness.loadedModel()
        harness.dismissed.failure = TestError()

        await model.hide(showID: HomeHarness.bear)

        #expect(model.saveError != nil)
        #expect(model.cards.contains { $0.id == HomeHarness.bear })
    }

    @Test func theWatchlistCanBeTrimmedWithAnUndo() async {
        harness.watchlist.rows = [DataFixtures.watchlistItem(show: 50, name: "Slow Horses")]
        let model = await harness.loadedModel()
        #expect(model.watchlist.map(\.showName) == ["Slow Horses"])

        await model.removeFromWatchlist(ShowRef(id: 50, name: "Slow Horses", posterPath: nil))
        #expect(model.watchlist.isEmpty)
        #expect(model.undo.current?.message == "Removed Slow Horses from Watchlist")

        await model.undo.perform()
        #expect(model.watchlist.map(\.showID) == [50])
    }

    @Test func aWatchlistRemovalThatDoesntSaveSaysSo() async {
        harness.watchlist.rows = [DataFixtures.watchlistItem(show: 50, name: "Slow Horses")]
        let model = await harness.loadedModel()
        harness.watchlist.failure = TestError()

        await model.removeFromWatchlist(ShowRef(id: 50, name: "Slow Horses", posterPath: nil))

        #expect(model.saveError != nil)
        #expect(model.watchlist.count == 1)
    }

    @Test func aFailedFirstLoadSaysWhyAndCanBeRetried() async {
        harness.watched.failure = TestError()
        let model = harness.model()

        await model.load()
        #expect(model.phase == .failed)
        #expect(model.loadError == DataError.message(for: TestError()))

        harness.watched.failure = nil
        await model.load()
        #expect(model.phase == .loaded)
        #expect(model.loadError == nil)
        await model.load()
        #expect(model.cards.count == 3)
    }

    @Test func aFailedStatusLoadFallsBackToAGeneralMessage() async {
        harness.dropped.failure = TestError()
        let model = harness.model()

        await model.load()

        #expect(model.phase == .failed)
        #expect(model.loadError != nil)
    }

    @Test func aFailedRefreshKeepsWhatWasShowing() async {
        let model = await harness.loadedModel()
        harness.started.failure = TestError()

        await model.refresh()

        #expect(model.phase == .loaded)
        #expect(model.loadError != nil)
    }

    @Test func homeRereadsOnlyOnceItHasGoneStale() async {
        let model = await harness.loadedModel()
        harness.watch(HomeHarness.bear, "The Bear", season: 1, episode: 2, at: "2026-06-01T20:00:00Z")
        harness.summarize()

        await model.refreshIfStale()
        #expect(model.cards.first { $0.id == HomeHarness.bear }?.readyEpisode?.episodeNumber == 2)

        harness.clock.advance(by: 601)
        await model.refreshIfStale()
        #expect(model.cards.first?.id == HomeHarness.bear)
        #expect(model.cards.first?.readyEpisode?.seasonNumber == 2)
    }

    @Test func aModelThatNeverLoadedDoesNotRefreshWhenStale() async {
        let model = harness.model()
        await model.refreshIfStale()
        #expect(model.phase == .idle)
    }

    @Test func aSeasonThatFailsToLoadMarksTheCard() async {
        harness.tmdb.configure { $0.seasons[HomeHarness.bear] = [:] }
        let model = await harness.loadedModel()

        let bear = model.cards.first { $0.id == HomeHarness.bear }
        #expect(bear?.failedToLoad == true)
        #expect(bear?.status == nil)
    }

    @Test func aShowWithNoSeasonsIsCaughtUp() async {
        harness.tmdb.configure { $0.details[HomeHarness.shogun] = TmdbFixtures.showDetail(id: HomeHarness.shogun, name: "Shōgun") }
        let model = await harness.loadedModel()

        #expect(model.cards.first { $0.id == HomeHarness.shogun }?.status == .caughtUp)
    }

    @Test func theEnrichmentKeyNamesTheShowsAndTheirCurrentSeasons() async {
        let model = harness.model()
        let before = model.enrichmentKey
        await model.load()
        #expect(model.enrichmentKey != before)
    }

    @Test func theGreetingFollowsTheHour() {
        #expect(Greeting(hour: 2) == .lateNight)
        #expect(Greeting(hour: 5) == .morning)
        #expect(Greeting(hour: 12) == .afternoon)
        #expect(Greeting(hour: 18) == .evening)
        #expect(harness.model().greeting == .afternoon)
        #expect(Greeting.current(now: HomeHarness.today, calendar: HomeHarness.calendar) == .afternoon)
    }

    @Test func aSavedShowIsStartedFromTheWatchlistAndItsFirstEpisodeWaits() async throws {
        harness.watchlist.rows = [DataFixtures.watchlistItem(show: 60, name: "Slow Horses")]
        harness.tmdb.configure { answers in
            answers.details[60] = TmdbFixtures.showDetail(
                id: 60, name: "Slow Horses", seasons: [TmdbFixtures.seasonSummary(number: 1, episodes: 1)], episodes: 1
            )
            answers.seasons[60] = [1: TmdbFixtures.seasonDetail(episodes: [TmdbFixtures.episode(number: 1, airDate: "2022-04-01")])]
        }
        let model = await harness.loadedModel()
        let horses = try #require(model.watchlist.first?.show)
        #expect(model.canStart(horses))

        await model.startWatching(horses)

        #expect(model.watchlist.isEmpty)
        #expect(!model.canStart(horses))
        #expect(model.cards.first { $0.id == 60 }?.readyEpisode?.episodeNumber == 1)

        harness.started.failure = TestError()
        await model.startWatching(ShowRef(id: 61, name: "Silo", posterPath: nil))
        #expect(model.saveError != nil)
    }

    @Test func aRefreshCutShortKeepsTheShowsAndSaysNothing() async {
        let model = await harness.loadedModel()
        let refresh = Task { await model.refresh() }
        refresh.cancel()
        await refresh.value

        #expect(model.phase == .loaded)
        #expect(model.loadError == nil)
        #expect(!model.cards.isEmpty)
    }
}

extension HomeModelTests {
    @Test func leavingHomeWhileItReadsCostsNoSecondRead() async {
        let model = harness.model()
        let opening = Task { await model.load() }
        opening.cancel()
        await opening.value
        #expect(model.phase == .idle)

        await model.load()
        #expect(model.phase == .loaded)
        #expect(harness.ratings.fetches == 1)
    }

    @Test func homeReadsNothingOnceSignedOut() async {
        let model = await harness.loadedModel()
        harness.library.close()

        await model.refresh()
        #expect(harness.ratings.fetches == 1)
    }

    @Test func homeReadsTheMembersListsForItsShelf() async {
        harness.lists.lists = [ShowListSummary(list: DataFixtures.list(name: "Comfort"), itemCount: 3)]

        let model = await harness.loadedModel()

        #expect(model.lists.map(\.list.name) == ["Comfort"])
    }

    @Test func aWatchlistThatFailsToLoadFailsTheFirstLoad() async {
        harness.watchlist.failure = TestError()
        let model = harness.model()

        await model.load()

        #expect(model.phase == .failed)
        #expect(model.loadError == DataError.message(for: TestError()))
    }
}
