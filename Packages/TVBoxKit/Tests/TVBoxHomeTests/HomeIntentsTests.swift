import Foundation
import Testing
import TVBoxData
import TVBoxHome
import TVBoxIntents
import TVBoxTestSupport

@MainActor
struct HomeIntentsTests {
    private let harness = HomeHarness()
    private let severance = ShowEntity(id: HomeHarness.severance, name: "Severance", posterPath: nil)
    private let bear = ShowEntity(id: HomeHarness.bear, name: "The Bear", posterPath: nil)
    private let shogun = ShowEntity(id: HomeHarness.shogun, name: "Shōgun", posterPath: nil)

    @Test func waitingEpisodesReadHomeFirstAndListWhatIsOut() async throws {
        let model = harness.model()

        let waiting = try await model.waitingEpisodes()

        #expect(waiting.map(\.showID) == [HomeHarness.severance, HomeHarness.bear])
        #expect(waiting.first?.code == "S2 E1")
        #expect(waiting.first?.isNew == true)
        #expect(waiting.first?.watched == 3)
        #expect(waiting.first?.total == 5)
        #expect(waiting.first?.show.name == severance.name)
    }

    @Test func homeOffersShowsToBeginWithOnlyUntilTheresOneOfYourOwn() async {
        let model = harness.model()
        #expect(model.hasNoShows)
        await model.load()
        #expect(!model.hasNoShows)
    }

    @Test func trackedShowsListEveryShowOnceIncludingTheWatchlist() async {
        harness.watchlist.rows = [
            DataFixtures.watchlistItem(show: 50, name: "Slow Horses"),
            DataFixtures.watchlistItem(show: HomeHarness.bear, name: "The Bear")
        ]
        let model = await harness.loadedModel()

        #expect(Set(model.trackedShows.map(\.id)) == [HomeHarness.severance, HomeHarness.bear, HomeHarness.shogun, 50])
        #expect(model.trackedShows.count == 4)
    }

    @Test func aShowWatchedToItsLastEpisodeCountsAsFinished() async {
        let model = harness.model()
        #expect(model.finishedShows == nil)
        await model.load()
        #expect(model.finishedShows == [])

        for number in 4 ... 5 { harness.watch(HomeHarness.severance, "Severance", season: 2, episode: number, at: "2026-05-31T20:00:00Z") }
        harness.summarize()
        await model.refresh()
        #expect(model.finishedShows == [HomeHarness.severance])
    }

    @Test func loggingTheNextEpisodeSaysWhatComesAfterIt() async throws {
        let model = harness.model()

        let marked = try await model.logNextEpisode(of: bear)

        let next = model.episodesWaiting?.first { $0.showID == HomeHarness.bear }
        #expect(marked == MarkedEpisode(showName: "The Bear", season: 1, number: 2, next: next))
        #expect(marked.next?.code == "S2 E1")
        let caughtUp = try await model.logNextEpisode(of: severance)
        #expect(caughtUp.next == nil)
    }

    @Test func loggingAShowWithNothingOutSaysSo() async {
        let model = harness.model()

        await #expect(throws: WatchNextError.nothingWaiting(showName: "Shōgun")) { try await model.logNextEpisode(of: shogun) }
    }

    @Test func aLogThatDoesntSaveSaysWhy() async {
        let model = await harness.loadedModel()
        harness.watched.failure = TestError()

        await #expect(throws: WatchNextError.self) { try await model.logNextEpisode(of: bear) }
        await #expect(throws: WatchNextError.self) { try await model.logEpisode(of: bear, season: 2, number: 1) }
    }

    @Test func anEpisodeIsLoggedBySeasonAndNumber() async throws {
        let model = harness.model()

        let marked = try await model.logEpisode(of: bear, season: 1, number: 2)

        #expect(marked.showName == "The Bear")
        #expect(marked.next?.code == "S2 E1")
        #expect(harness.watched.upserted.last?.first?.episodeNumber == 2)
    }

    @Test func anEpisodeThatDoesntExistSaysSo() async {
        let model = harness.model()

        await #expect(throws: WatchNextError.noSuchEpisode(showName: "The Bear", season: 1, number: 9)) {
            try await model.logEpisode(of: bear, season: 1, number: 9)
        }
        await #expect(throws: WatchNextError.noSuchEpisode(showName: "Shōgun", season: 1, number: 1)) {
            try await model.logEpisode(of: shogun, season: 1, number: 1)
        }
    }

    @Test func anEpisodeThatCantBeReadSaysWhyRatherThanThatItDoesntExist() async {
        let model = harness.model()
        harness.tmdb.configure { $0.thrown = URLError(.notConnectedToInternet) }

        await #expect(throws: WatchNextError.loadFailed(message: DataError.message(for: URLError(.notConnectedToInternet)))) {
            try await model.logEpisode(of: bear, season: 1, number: 2)
        }
    }

    @Test func anyShowIsFoundByItsIDTrackedOrNot() async {
        harness.tmdb.configure { $0.details[60] = TmdbFixtures.showDetail(id: 60, name: "Andor", episodes: 12) }
        let model = await harness.loadedModel()

        #expect(await model.showEntity(id: HomeHarness.shogun)?.name == "Shōgun")
        #expect(await model.showEntity(id: 60)?.name == "Andor")
        #expect(await model.showEntity(id: 404) == nil)
    }

    @Test func aShowIsSavedToTheWatchlistOnlyOnce() async throws {
        let model = harness.model()
        let horses = ShowEntity(id: 50, name: "Slow Horses", posterPath: nil)

        #expect(try await model.addToWatchlist(horses))
        #expect(try await !model.addToWatchlist(horses))
        harness.watchlist.failure = TestError()
        await #expect(throws: WatchNextError.self) { try await model.addToWatchlist(severance) }
    }
}
