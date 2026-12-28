import Foundation
import Testing
@testable import TVBoxActivity
import TVBoxData
import TVBoxTestSupport

@MainActor
struct ActivityModelTests {
    let me = DataFixtures.userID
    let adaID = UUID()
    let graceID = UUID()
    let now = DataFixtures.date("2026-06-01T12:00:00Z")
    private let watched = FakeWatchedBackend()
    let ratings = FakeShowRowBackend<ShowRating>()
    let started = FakeShowRowBackend<ShowStarted>()
    private let followsBackend = FakeFollowsBackend()
    private let membersBackend = FakeMembersBackend()
    private let seasonRatings = FakeSeasonRatingBackend()
    private let changes = FakeGroupChangesBackend()
    private let suite = TestDefaults()
    var defaults: UserDefaults { suite.values }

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
    }

    private func makeModel(sleep: @escaping @Sendable (Duration) async throws -> Void = { _ in }) -> ActivityModel {
        let library = LibraryBackends.fakes(
            watched: watched, ratings: ratings, started: started, follows: followsBackend, seasonRatings: seasonRatings
        )
        let services = ActivityServices(
            library: library, members: membersBackend, changes: changes,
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
    func modelFollowingBoth() async -> ActivityModel {
        followsBackend.follows.append(DataFixtures.follow(follower: me, followed: adaID))
        return await loadedModel()
    }

    func loadedModel() async -> ActivityModel {
        let model = makeModel()
        await model.load()
        return model
    }

    func showNames(_ model: ActivityModel) -> [String] {
        model.days.flatMap(\.items).compactMap { item in
            if case .show(let event) = item { return event.showName }
            return nil
        }
    }

    @Test func followingShowsOnlyThePeopleTheMemberFollows() async {
        let model = await loadedModel()

        #expect(model.phase == .loaded)
        #expect(showNames(model) == ["Andor"])
        #expect(model.watching.map(\.latest.activity.showName) == ["The Bear"])
        #expect(model.watching.map(\.id) == [graceID])
        #expect(!model.followsNobody)
    }

    @Test func theFeedHasEveryoneFollowedWithWhoTheyFollowAndTheUndatedLast() async {
        let model = await modelFollowingBoth()

        #expect(model.days.count == 3)
        #expect(model.days.last?.day == nil)
        #expect(showNames(model) == ["Andor", "Severance", "Lost"])
        let follows = model.days.flatMap(\.items).filter { if case .follow = $0 { true } else { false } }
        #expect(follows.count == 1)
        #expect(model.watching.map(\.latest.activity.showName) == ["The Bear", "Shōgun"])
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

    @Test func followingNobodyLeavesTheFeedEmptyAndSaysSo() async {
        followsBackend.follows = []
        let model = await loadedModel()
        #expect(model.phase == .loaded)
        #expect(model.followsNobody)
        #expect(model.isEmpty)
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
        #expect(model.watching.map(\.userID).contains(adaID))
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
}

extension ActivityModelTests {
    @Test func aFeedKeepsItsDaysNewestFirstWithEachDayItsOwnID() async {
        let model = await modelFollowingBoth()

        let dated = model.days.compactMap(\.day)
        #expect(dated == dated.sorted(by: >))
        #expect(model.days.map(\.id) == model.days.map { $0.day ?? .distantPast })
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
    }

    @Test func aMemberListedTwiceStillLoadsTheFeed() async {
        membersBackend.members += membersBackend.members
        let model = await modelFollowingBoth()

        #expect(model.phase == .loaded)
        #expect(!model.days.isEmpty)
    }

    @Test func theDefaultClockReadsTheTimeAndSleeps() async throws {
        let clock = ActivityClock()
        #expect(abs(clock.now().timeIntervalSinceNow) < 1)
        try await clock.sleep(.zero)
    }
}
