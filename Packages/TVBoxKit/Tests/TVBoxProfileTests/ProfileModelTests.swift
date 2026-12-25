import Foundation
import Synchronization
import Testing
import TVBoxData
import TVBoxProfile
import TVBoxRecap
import TVBoxTestSupport

@MainActor
struct ProfileModelTests {
    private let tmdb = FakeTmdbService()
    private let watched = FakeWatchedBackend()
    private let ratings = FakeShowRowBackend<ShowRating>()
    private let seasonRatings = FakeSeasonRatingBackend()
    private let watchlist = FakeShowRowBackend<WatchlistItem>()
    private let dropped = FakeShowRowBackend<ShowDropped>()
    private let lists = FakeListsBackend()
    private let follows = FakeFollowsBackend()
    private let userID = DataFixtures.userID

    private func makeModel(day: TestDay = TestDay("2026-07-01T12:00:00Z")) -> ProfileModel {
        let library = UserLibrary(userID: userID, backends: LibraryBackends(
            watched: watched, ratings: ratings, watchlist: watchlist, started: FakeShowRowBackend<ShowStarted>(),
            dismissed: FakeShowRowBackend<ShowDismissed>(), dropped: dropped, rewatches: FakeRewatchBackend(),
            lists: lists, follows: follows, seasonRatings: seasonRatings
        ))
        let catalog = ShowCatalog(tmdb: tmdb, tvmaze: FakeTvmazeService(), splits: FakeSeasonSplitBackend())
        let services = ProfileServices(
            watched: watched, catalog: catalog,
            streaming: StreamingResolver(tmdb: tmdb, overrides: FakeStreamingOverrideBackend()), region: "US", now: { day.date }
        )
        return ProfileModel(library: library, services: services)
    }

    private func seed() {
        ratings.rows = [
            DataFixtures.showRating(show: 1, name: "Severance", rating: 5),
            DataFixtures.showRating(show: 2, name: "The Bear", rating: 3)
        ]
        watched.summaries = [DataFixtures.showSummary(show: 1, name: "Severance", watched: 9, total: 9)]
        watched.episodes = [DataFixtures.episode(show: 1, name: "Severance", episode: 1, at: "2026-03-01T12:00:00Z")]
        watchlist.rows = [DataFixtures.watchlistItem(show: 7, name: "Slow Horses")]
        dropped.rows = [DataFixtures.dropped(show: 8, name: "Andor")]
        follows.follows = [
            DataFixtures.follow(follower: userID, followed: DataFixtures.otherUserID),
            DataFixtures.follow(follower: DataFixtures.otherUserID, followed: userID),
            DataFixtures.follow(follower: UUID(), followed: userID)
        ]
        tmdb.configure { answers in
            let appleTV = TmdbFixtures.provider(350, "Apple TV+")
            answers.providers[1] = TmdbFixtures.watchProviders(showID: 1, regions: ["US": ["flatrate": [appleTV]]])
            answers.providers[7] = TmdbFixtures.watchProviders(showID: 7, regions: ["US": ["flatrate": [appleTV]]])
            answers.details[1] = TmdbFixtures.showDetail(id: 1, name: "Severance")
        }
    }

    @Test func aProfileOpenedAgainShowsAtOnceAndReadsItselfAgainOnlyWhenStale() async {
        seed()
        let model = makeModel()
        await model.refreshIfStale()
        #expect(model.phase == .idle, "nothing to refresh before the first read")
        await model.load()
        follows.follows.append(DataFixtures.follow(follower: UUID(), followed: userID))

        await model.refreshIfStale()
        #expect(model.followerCount == 2)
        await model.refreshIfStale(now: .now.addingTimeInterval(.staleProfile))
        #expect(model.followerCount == 3)
    }

    @Test func loadingGathersStatsTheDiaryAndFollows() async {
        seed()
        let model = makeModel()

        await model.load()

        #expect(model.phase == .loaded)
        #expect(model.stats.showsRated == 2)
        #expect(model.ratings.average == 4)
        #expect(model.diary.map(\.showID).contains(1))
        #expect(model.history.map(\.showID).sorted() == [1, 2])
        #expect(model.watchlist.map(\.showID) == [7])
        #expect(model.dropped.map(\.showID) == [8])
        #expect(model.followingCount == 1)
        #expect(model.followerCount == 2)
        #expect(model.followingIDs.count == 1)
        #expect(model.followerIDs.count == 2)
        #expect(model.providers[1]?.name == "Apple TV+")
        #expect(model.providers[7]?.name == "Apple TV+")
        #expect(model.providers[8] == nil)
        #expect(model.platformNames[1] == ["Apple TV"])
        #expect(Array(model.serviceLogos.keys) == ["Apple TV"])
        #expect(model.latestActiveYear == 2026)
        #expect(model.yearInReview().recap?.episodesWatched == 1)
    }

    @Test func ratedSeasonsCountForTheirShowUntilItIsRated() async {
        seed()
        watched.summaries.append(DataFixtures.showSummary(show: 3, name: "Andor", watched: 12, total: 24))
        seasonRatings.ratings = [
            DataFixtures.seasonRating(show: 3, name: "Andor", season: 1, rating: 4.5),
            DataFixtures.seasonRating(show: 4, name: "Untracked", season: 1, rating: 2)
        ]
        let model = makeModel()
        await model.load()

        #expect(model.stats.showsRated == 4)
        #expect(model.rated.seasonCounts == [3: 1, 4: 1])
        #expect(model.history.map(\.showID).sorted() == [1, 2], "a rated season doesn't finish a show")
    }

    @Test func finishedShowsWithoutStarsWaitToBeRatedFromTheProfile() async throws {
        seed()
        watched.summaries.append(DataFixtures.showSummary(show: 3, name: "Andor", watched: 24, total: 24))
        let model = makeModel()
        await model.load()
        let show = try #require(model.unrated.first)
        #expect(model.unrated.map(\.showID) == [3])

        ratings.failure = TestError()
        await model.rate(show, rating: 4)
        #expect(model.unrated.count == 1)
        #expect(model.saveError != nil)

        ratings.failure = nil
        await model.rate(show, rating: 4)
        #expect(model.unrated.isEmpty)
        #expect(model.stats.showsRated == 3)
        #expect(model.undo.current != nil)
    }

    @Test func watchTimeTotalsTheDiaryByYearAndMovesOnWithTheDay() async {
        seed()
        watched.episodes.append(DataFixtures.episode(show: 1, name: "Severance", episode: 2, at: "2025-05-01T12:00:00Z"))
        let day = TestDay("2026-07-01T12:00:00Z")
        let model = makeModel(day: day)
        await model.load()

        let watch = model.watchTime()
        #expect(watch.years.map(\.episodes) == [1, 1])
        #expect(model.watchTime() == watch, "worked out once until something changes")
        await model.refresh()
        day.move(to: "2027-01-05T12:00:00Z")
        #expect(model.watchTime().years.first?.scope == .year(2026), "the page holds still until the day changes")
        model.dayChanged()
        #expect(model.watchTime().years.first?.scope == .year(2027))
    }

    @Test func yearInReviewHasItsCardInDecemberAndJanuaryAndIsAlwaysThereToOpen() async {
        seed()
        watched.episodes.append(DataFixtures.episode(show: 1, name: "Severance", episode: 2, at: "2025-05-01T12:00:00Z"))
        let day = TestDay("2026-07-01T12:00:00Z")
        let model = makeModel(day: day)
        #expect(model.reviewYear == nil, "nothing to look back on before the first read")
        await model.load()

        #expect(model.featuredYear == nil)
        #expect(model.reviewYear == 2026)
        #expect(model.yearInReview(opening: 2025).recap?.year == 2025)
        day.move(to: "2026-12-10T12:00:00Z")
        model.dayChanged()
        #expect(model.featuredYear == 2026)

        watched.episodes.append(DataFixtures.episode(show: 1, name: "Severance", episode: 3, at: "2027-01-02T12:00:00Z"))
        await model.refresh()
        day.move(to: "2027-01-10T12:00:00Z")
        model.dayChanged()
        #expect(model.latestActiveYear == 2027)
        #expect(model.featuredYear == 2026)
        #expect(model.reviewYear == 2026, "January still opens on the year that just ended")
        day.move(to: "2028-12-10T12:00:00Z")
        model.dayChanged()
        #expect(model.featuredYear == nil, "a year with nothing in it has no card")
    }

    @Test func aFailedLoadSaysWhyAndARetryRecovers() async {
        seed()
        watched.failure = TestError()
        let model = makeModel()

        await model.load()
        #expect(model.phase == .failed)
        #expect(model.loadError != nil)

        watched.failure = nil
        await model.load()
        #expect(model.phase == .loaded)
        await model.load()
        #expect(model.loadError == nil)
    }

    @Test func aFailedStoreFallsBackToAGeneralMessage() async {
        lists.failure = TestError()
        let model = makeModel()

        await model.load()

        #expect(model.phase == .failed)
        #expect(model.loadError != nil)
    }

    @Test func historyOrdersAndGroupsByService() async {
        seed()
        let model = makeModel()
        await model.load()

        #expect(model.history(filteredBy: HistoryFilter(), order: .rating).map(\.showID) == [1, 2])
        #expect(model.history(filteredBy: HistoryFilter(), order: .name).map(\.showName) == ["Severance", "The Bear"])
        #expect(model.history(filteredBy: HistoryFilter(), order: .finished).first?.showID == 1)
        #expect(model.history(filteredBy: HistoryFilter(), order: .recent).count == 2)
        let groups = model.historyByService(filteredBy: HistoryFilter())
        #expect(groups.map(\.id) == ["Apple TV+", ""])
        #expect(groups.last?.provider == nil)
    }

    @Test func detailFiltersWaitForTheShowsDetails() async {
        seed()
        let model = makeModel()
        await model.load()
        var filter = HistoryFilter()
        filter.statuses = ["Returning Series"]

        #expect(model.history(filteredBy: filter, order: .recent).isEmpty)
        await model.loadDetails()
        await model.loadDetails()
        #expect(model.detailsPhase == .loaded)
        #expect(model.history(filteredBy: filter, order: .recent).map(\.showID) == [1])
        #expect(model.historyFacets.statuses == ["Returning Series"])
        await model.refresh()
        #expect(model.detailsPhase == .idle)
    }

    @Test func detailsThatFailToLoadCanBeTriedAgain() async {
        seed()
        let model = makeModel()
        await model.load()
        tmdb.configure { $0.thrown = URLError(.notConnectedToInternet) }

        await model.loadDetails()
        #expect(model.detailsPhase == .failed)

        tmdb.configure { $0.thrown = nil }
        await model.loadDetails()
        #expect(model.detailsPhase == .loaded)
    }

    @Test func theWatchlistAndDroppedCanBeTrimmedWithAnUndo() async {
        seed()
        let model = makeModel()
        await model.load()

        await model.removeFromWatchlist(showID: 7, name: "Slow Horses")
        #expect(model.watchlist.isEmpty)
        #expect(model.undo.current?.message == "Removed Slow Horses from Watchlist")

        await model.resume(showID: 8, name: "Andor")
        #expect(model.dropped.isEmpty)
        #expect(model.undo.current?.message == "Picked Andor back up")
        await model.undo.perform()
        #expect(model.dropped.map(\.showID) == [8])
    }

    @Test func changesThatDontSaveSaySo() async {
        seed()
        let model = makeModel()
        await model.load()
        watchlist.failure = TestError()
        dropped.failure = TestError()

        await model.removeFromWatchlist(showID: 7, name: "Slow Horses")
        #expect(model.saveError != nil)
        model.dismissSaveError()
        await model.resume(showID: 8, name: "Andor")
        #expect(model.saveError != nil)
    }

    @Test func aNewListNeedsAName() async {
        let model = makeModel()
        await model.load()

        #expect(!(await model.createList(named: "   ")))
        #expect(await model.createList(named: " Favorites "))
        #expect(model.lists.map(\.list.name) == ["Favorites"])

        lists.failure = TestError()
        #expect(!(await model.createList(named: "Comfort")))
        #expect(model.saveError != nil)
    }

    @Test func followsCanBeReadAgainOnTheirOwn() async {
        let model = makeModel()
        await model.load()
        #expect(model.followerCount == 0)
        #expect(model.latestActiveYear == nil)

        follows.follows = [DataFixtures.follow(follower: DataFixtures.otherUserID, followed: DataFixtures.userID)]
        await model.reloadFollows()

        #expect(model.followerIDs == [DataFixtures.otherUserID])
    }
}

/// A day the test moves by hand.
private final class TestDay: Sendable {
    private let day: Mutex<Date>

    init(_ day: String) {
        self.day = Mutex(DataFixtures.date(day))
    }

    var date: Date { day.withLock(\.self) }

    func move(to day: String) {
        self.day.withLock { $0 = DataFixtures.date(day) }
    }
}

private extension TimeInterval {
    /// Longer than a profile stays current.
    static let staleProfile: TimeInterval = 120
}
