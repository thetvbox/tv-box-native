import Foundation
import Testing
@testable import TVBoxActivity
import TVBoxData
import TVBoxTestSupport

@MainActor
struct ActivityModelTests {
    private let me = DataFixtures.userID
    private let adaID = UUID()
    private let graceID = UUID()
    private let now = DataFixtures.date("2026-06-01T12:00:00Z")
    private let watched = FakeWatchedBackend()
    private let ratings = FakeShowRowBackend<ShowRating>()
    private let started = FakeShowRowBackend<ShowStarted>()
    private let followsBackend = FakeFollowsBackend()
    private let membersBackend = FakeMembersBackend()
    private let seasonRatings = FakeSeasonRatingBackend()
    private let tmdb = FakeTmdbService()
    private let changes = FakeGroupChangesBackend()
    private let suite = TestDefaults()
    private var defaults: UserDefaults { suite.values }

    private static let drama = (id: 18, name: "Drama")
    private static let comedy = (id: 35, name: "Comedy")

    init() {
        membersBackend.members = [
            DataFixtures.member(id: me, username: "me"),
            DataFixtures.member(id: adaID, username: "ada", firstName: "Ada", isOpen: true),
            DataFixtures.member(id: graceID, username: "grace", firstName: "Grace", isOpen: true)
        ]
        ratings.rows = [
            DataFixtures.showRating(user: graceID, show: 1, name: "Andor", rating: 4.5, at: "2026-06-01T10:00:00Z"),
            DataFixtures.showRating(user: adaID, show: 2, name: "Severance", rating: 3, at: "2026-05-31T10:00:00Z")
        ]
        watched.summaries = [
            DataFixtures.showSummary(
                user: adaID, show: 3, name: "Lost", watched: 10, total: 10, lastWatchedAt: "1970-01-01T00:00:00Z", unknown: true
            ),
            DataFixtures.showSummary(user: graceID, show: 4, name: "The Bear", total: 10, lastWatchedAt: "2026-06-01T09:00:00Z"),
            DataFixtures.showSummary(user: me, show: 6, name: "Mine", watched: 2, total: 10, lastWatchedAt: "2026-06-01T11:00:00Z")
        ]
        started.rows = [DataFixtures.started(user: adaID, show: 5, name: "Shōgun", at: "2026-05-30T10:00:00Z")]
        followsBackend.open = [adaID, graceID]
        followsBackend.follows = [
            DataFixtures.follow(follower: adaID, followed: me, at: "2026-06-01T08:00:00Z"),
            DataFixtures.follow(follower: me, followed: graceID)
        ]
        tmdb.configure { answers in
            answers.details[4] = TmdbFixtures.showDetail(id: 4, genres: [Self.drama, Self.comedy])
            answers.details[5] = TmdbFixtures.showDetail(id: 5, genres: [Self.drama])
        }
    }

    private func makeModel(sleep: @escaping @Sendable (Duration) async throws -> Void = { _ in }) -> ActivityModel {
        let library = LibraryBackends.fakes(
            watched: watched, ratings: ratings, started: started, follows: followsBackend, seasonRatings: seasonRatings
        )
        let catalog = ShowCatalog(tmdb: tmdb, tvmaze: FakeTvmazeService(), splits: FakeSeasonSplitBackend())
        let services = ActivityServices(
            library: library, members: membersBackend, changes: changes, catalog: catalog,
            reactions: FakeReactionsBackend()
        )
        let now = now
        return ActivityModel(
            services: services,
            follows: FollowStore(backend: followsBackend, userID: me),
            seen: ActivitySeenStore(defaults: defaults, userID: me),
            userID: me,
            clock: ActivityClock(calendar: .utc, now: { now }, sleep: sleep)
        )
    }

    /// The feed for someone who follows Ada as well as Grace.
    private func modelFollowingBoth() async -> ActivityModel {
        followsBackend.follows.append(DataFixtures.follow(follower: me, followed: adaID))
        return await loadedModel()
    }

    private func loadedModel() async -> ActivityModel {
        let model = makeModel()
        await model.load()
        return model
    }

    private func showNames(_ model: ActivityModel) -> [String] {
        model.days.flatMap(\.items).compactMap { item in
            if case .show(let event) = item { return event.showName }
            return nil
        }
    }

    @Test func followingShowsOnlyThePeopleTheMemberFollows() async {
        let model = await loadedModel()

        #expect(model.phase == .loaded)
        #expect(model.scope == .following)
        #expect(showNames(model) == ["Andor"])
        #expect(model.watching.map(\.activity.showName) == ["The Bear"])
        #expect(model.people.map(\.member.username) == ["grace"])
        #expect(model.people.first?.count == 2)
        #expect(!model.followsNobody)
    }

    @Test func theFeedHasEveryoneFollowedWithWhoTheyFollowAndTheUndatedLast() async {
        let model = await modelFollowingBoth()

        #expect(model.days.count == 3)
        #expect(model.days.last?.day == nil)
        #expect(showNames(model) == ["Andor", "Severance", "Lost"])
        let follows = model.days.flatMap(\.items).filter { if case .follow = $0 { true } else { false } }
        #expect(follows.count == 1)
        #expect(model.watching.map(\.activity.showName) == ["The Bear", "Shōgun"])
        #expect(!model.watching.contains { $0.userID == me })
    }

    @Test func whoAFriendFollowedIsNamedOnlyWhenTheirShowsAreOpenToYou() async {
        let linus = DataFixtures.member(username: "linus")
        membersBackend.members.append(linus)
        followsBackend.follows.append(DataFixtures.follow(follower: graceID, followed: linus.id))
        let model = await loadedModel()

        let named = model.days.flatMap(\.items).compactMap { item in
            if case .follow(let event) = item { event.followedUsername } else { nil }
        }
        #expect(!named.contains("linus"))
    }

    @Test func followingNobodyStartsOnTrendingOnceButAManualChoiceStays() async {
        followsBackend.follows = []
        let model = await loadedModel()
        #expect(model.scope == .trending)
        #expect(model.followsNobody)
        #expect(model.isEmpty)

        model.choose(.following)
        await model.refresh()

        #expect(model.scope == .following)
    }

    @Test func pickingAPersonNarrowsTheFeedAndTheShelfAndUnfollowingDropsThem() async {
        let model = await modelFollowingBoth()

        model.toggle(person: adaID)

        #expect(model.isFiltering)
        #expect(showNames(model) == ["Severance", "Lost"])
        #expect(model.watching.map(\.userID) == [adaID])
        await model.unfollow(DataFixtures.member(id: adaID, username: "ada"))
        #expect(!model.isFiltering)
        model.toggle(person: graceID)
        model.toggle(person: graceID)
        #expect(!model.isFiltering)
    }

    @Test func genresNarrowOnlyTheShelfAndCountItsShows() async {
        let model = await modelFollowingBoth()

        #expect(model.genres.map(\.genre.name) == ["Drama", "Comedy"])
        #expect(model.genres.first?.count == 2)
        model.toggle(genre: Self.comedy.id)

        #expect(model.watching.map(\.activity.showName) == ["The Bear"])
        #expect(showNames(model).count == 3)
        model.toggle(person: adaID)
        #expect(model.selectedGenres.isEmpty)
        model.toggle(genre: Self.drama.id)
        model.clearFilters()
        #expect(!model.isFiltering)
    }

    @Test func theBadgeCountsWhatOthersDidSinceTheLastVisitAndAVisitMarksItNew() async {
        defaults.set(DataFixtures.date("2026-06-01T07:00:00Z"), forKey: ActivityConstants.lastSeenKey(for: me))
        let model = await modelFollowingBoth()

        #expect(model.newCount == 2)
        let newest = model.days.first?.items.first
        #expect(newest.map(model.isNew) == false)

        model.beginVisit()

        #expect(model.newCount == 0)
        #expect(newest.map(model.isNew) == true)
        #expect(defaults.object(forKey: ActivityConstants.lastSeenKey(for: me)) as? Date == now)
    }

    @Test func aFirstVisitBeforeAnythingWasSeenMarksOnlyWhatArrivesAfterIt() async {
        let model = makeModel()
        model.beginVisit()
        await model.load()

        #expect(!model.days.flatMap(\.items).contains(where: model.isNew))
    }

    @Test func theFirstLoadStartsCountingFromNow() async {
        let model = await loadedModel()

        #expect(model.newCount == 0)
        #expect(defaults.object(forKey: ActivityConstants.lastSeenKey(for: me)) as? Date == now)
    }

    @Test func aFailedFirstLoadOffersTryAgainAndALaterFailureKeepsTheFeed() async {
        ratings.failure = TestError()
        let model = await loadedModel()
        #expect(model.phase == .failed)
        #expect(model.loadError != nil)

        ratings.failure = nil
        await model.load()
        #expect(model.phase == .loaded)
        ratings.failure = TestError()
        await model.refresh()

        #expect(model.phase == .loaded)
        #expect(model.loadError != nil)
        #expect(showNames(model) == ["Andor"])
    }

    @Test func aCancelledFirstLoadStartsOverNextTime() async {
        ratings.failure = CancellationError()
        let model = await loadedModel()

        #expect(model.phase == .idle)
        #expect(model.loadError == nil)
    }

    @Test func membersAreFoundByIDAndCanBeFollowedAndUnfollowedWithAnUndo() async throws {
        let model = await loadedModel()
        let ada = try #require(model.member(adaID))

        #expect(model.isMe(me))
        #expect(model.state(of: adaID) == .none)
        await model.follow(ada)
        #expect(model.state(of: adaID) == .following)
        await model.unfollow(ada)

        #expect(model.state(of: adaID) == .none)
        #expect(model.undo.current?.message == "Unfollowed @ada")
    }

    @Test func theFeedKnowsWhenSomeoneNewlyFollowedIsMissingFromIt() async throws {
        let model = await loadedModel()
        let ada = try #require(model.member(adaID))
        #expect(!model.isMissingSomeone)

        await model.follow(ada)
        #expect(model.isMissingSomeone)
        await model.refresh()

        #expect(!model.isMissingSomeone)
        #expect(model.people.map(\.id).contains(adaID))
    }

    @Test func aChangeAnywhereInTheGroupReadsTheFeedAgainAndMarksItNew() async {
        let model = await loadedModel()
        model.beginVisit()
        let following = Task { await model.followChanges() }
        #expect(await eventually { changes.listeners > 0 })

        ratings.rows.append(DataFixtures.showRating(user: graceID, show: 9, name: "Bluey", rating: 5, at: "2026-06-01T13:00:00Z"))
        changes.send()
        changes.send()
        #expect(await eventually { showNames(model).contains("Bluey") })

        #expect(showNames(model) == ["Bluey", "Andor"])
        #expect(model.days.first?.items.first.map(model.isNew) == true)
        changes.finish()
        await following.value
    }

    @Test func aChangeWhoseWaitIsCutShortReadsNothing() async {
        let model = makeModel { _ in throw CancellationError() }
        await model.load()
        let following = Task { await model.followChanges() }
        #expect(await eventually { changes.listeners > 0 })

        ratings.rows.append(DataFixtures.showRating(user: graceID, show: 9, name: "Bluey", rating: 5, at: "2026-06-01T11:00:00Z"))
        changes.send()
        for _ in 0..<100 { await Task.yield() }
        changes.finish()
        await following.value

        #expect(showNames(model) == ["Andor"])
    }

    @Test func unfollowingThePickedPersonDropsThemFromTheFilter() async throws {
        let model = await loadedModel()
        model.toggle(person: graceID)
        #expect(model.isFiltering)

        await model.unfollow(try #require(model.member(graceID)))

        #expect(!model.isFiltering)
        #expect(model.days.isEmpty)
        #expect(model.isEmpty)
    }
}

extension ActivityModelTests {
    @Test func nothingIsNewBeforeTheFirstLoadAndLoadingAgainReadsNothing() async {
        let model = makeModel()
        #expect(model.newCount == 0)

        await model.load()
        ratings.rows.append(DataFixtures.showRating(user: graceID, show: 9, name: "Bluey", rating: 5, at: "2026-06-01T11:00:00Z"))
        await model.load()

        #expect(showNames(model) == ["Andor"])
    }

    @Test func refreshingKeepsGenresAlreadyLearned() async {
        let model = await loadedModel()
        let genres = model.genres.map(\.genre.name)
        tmdb.configure { $0.failure = .notFound }

        await model.refresh()

        #expect(model.genres.map(\.genre.name) == genres)
        #expect(!genres.isEmpty)
    }
}

extension ActivityModelTests {
    @Test func someoneOnlyWatchingIsCountedAndEqualCountsSortByUsername() async {
        let linID = UUID()
        let kaiID = UUID()
        membersBackend.members += [DataFixtures.member(id: linID, username: "lin"), DataFixtures.member(id: kaiID, username: "kai")]
        started.rows += [
            DataFixtures.started(user: linID, show: 7, name: "Bluey", at: "2026-05-29T10:00:00Z"),
            DataFixtures.started(user: kaiID, show: 8, name: "Taskmaster", at: "2026-05-28T10:00:00Z")
        ]
        followsBackend.follows += [linID, kaiID].map { DataFixtures.follow(follower: me, followed: $0) }
        let model = await modelFollowingBoth()

        let newcomers = model.people.filter { [linID, kaiID].contains($0.member.id) }
        #expect(newcomers.map(\.member.username) == ["kai", "lin"])
        #expect(newcomers.allSatisfy { $0.count == 1 })
        model.toggle(genre: Self.drama.id)
        #expect(!model.watching.map(\.activity.showName).contains("Bluey"))
    }

    @Test func aFeedKeepsItsDaysNewestFirstWithEachDayItsOwnID() async {
        let model = await modelFollowingBoth()

        let dated = model.days.compactMap(\.day)
        #expect(dated == dated.sorted(by: >))
        #expect(model.days.map(\.id) == model.days.map { $0.day ?? .distantPast })
        #expect(ActivityScope.trending.id == .trending)
    }

    @Test func aLaterRefreshWithoutFollowsKeepsTheFeedAndSaysWhy() async {
        let model = await loadedModel()
        followsBackend.ownFollowsFailure = TestError()

        await model.refresh()

        #expect(model.phase == .loaded)
        #expect(model.loadError != nil)
    }

    @Test func aFirstLoadWithoutFollowsFailsAndSaysWhy() async {
        followsBackend.ownFollowsFailure = TestError()
        let model = makeModel()

        await model.load()

        #expect(model.phase == .failed)
        #expect(model.loadError != nil)
        #expect(model.scope == .following, "it doesn't claim you follow nobody")
    }

    @Test func aMemberListedTwiceStillLoadsTheFeed() async {
        membersBackend.members += membersBackend.members
        let model = await modelFollowingBoth()

        #expect(model.phase == .loaded)
        #expect(!model.days.isEmpty)
    }

    @Test func aGroupWithNobodyWatchingAsksForNoGenres() async {
        watched.summaries = []
        started.rows = []
        let model = await loadedModel()

        #expect(model.watching.isEmpty)
        #expect(model.genres.isEmpty)
    }

    @Test func theDefaultClockReadsTheTimeAndSleeps() async throws {
        let clock = ActivityClock()
        #expect(abs(clock.now().timeIntervalSinceNow) < 1)
        try await clock.sleep(.zero)
    }
}
