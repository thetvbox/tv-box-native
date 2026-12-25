import Foundation
import Testing
@testable import TVBoxActivity
import TVBoxData
import TVBoxTestSupport

@MainActor
struct ReactionsModelTests {
    private let me = DataFixtures.userID
    private let adaID = UUID()
    private let graceID = UUID()
    private let backend = FakeReactionsBackend()

    private func makeModel() -> ReactionsModel {
        let library = LibraryBackends(
            watched: FakeWatchedBackend(), ratings: FakeShowRowBackend(), watchlist: FakeShowRowBackend(), started: FakeShowRowBackend(),
            dismissed: FakeShowRowBackend(), dropped: FakeShowRowBackend(), rewatches: FakeRewatchBackend(),
            lists: FakeListsBackend(), follows: FakeFollowsBackend(), seasonRatings: FakeSeasonRatingBackend()
        )
        let catalog = ShowCatalog(tmdb: FakeTmdbService(), tvmaze: FakeTvmazeService(), splits: FakeSeasonSplitBackend())
        let services = ActivityServices(
            library: library, seasonRatings: FakeSeasonRatingBackend(), members: FakeMembersBackend(), changes: FakeGroupChangesBackend(),
            catalog: catalog, reactions: backend
        )
        return ReactionsModel(services: services, userID: me)
    }

    private func showItem(user: UUID, show: Int) -> ActivityFeedItem {
        let rating = WithUser(row: DataFixtures.showRating(user: user, show: show, name: "Andor"), username: "ada")
        let events = GroupActivity.events(ratings: [rating], summaries: [])
        return GroupActivity.feed(showEvents: events, followEvents: [])[0]
    }

    @Test func eachKindOfEntryHasItsOwnPlaceForReactions() throws {
        let season = WithUser(row: DataFixtures.seasonRating(user: adaID, show: 7, season: 2), username: "ada")
        let seasonEvent = try #require(GroupActivity.events(ratings: [], summaries: [], seasonRatings: [season]).first)
        let follows = GroupActivity.followEvents(
            [DataFixtures.follow(follower: adaID, followed: graceID)], usernames: [adaID: "ada", graceID: "grace"]
        )
        let follow = try #require(follows.first)

        #expect(showItem(user: adaID, show: 7).reactionTarget == ReactionTarget(userID: adaID, key: "show-7"))
        #expect(ActivityFeedItem.show(seasonEvent).reactionTarget.key == "show-7-season-2")
        #expect(ActivityFeedItem.follow(follow).reactionTarget == ReactionTarget(
            userID: adaID, key: "follow-\(graceID.uuidString.lowercased())"
        ))
    }

    @Test func talliesCountEachReactionAndSayWhetherTheMemberLeftOne() async {
        let andor = showItem(user: adaID, show: 1)
        let target = andor.reactionTarget
        backend.rows = [
            ActivityReaction(target: target, userID: graceID, emoji: .fire),
            ActivityReaction(target: target, userID: me, emoji: .heart),
            ActivityReaction(target: ReactionTarget(userID: adaID, key: "show-2"), userID: graceID, emoji: .laugh),
            ActivityReaction(target: target, userID: UUID(), emoji: .fire)
        ]
        let model = makeModel()
        await model.load()

        #expect(model.tallies(for: andor) == [
            ReactionTally(emoji: .heart, count: 1, includesMe: true),
            ReactionTally(emoji: .fire, count: 2, includesMe: false)
        ])
        #expect(model.mine(on: andor) == .heart)
        #expect(model.tallies(for: andor).first?.id == .heart)

        backend.readFailure = TestError()
        await model.load()
        #expect(model.tallies(for: andor).count == 2)
    }

    @Test func reactingReplacesTheMembersReactionAndTheSameOneTakesItBack() async {
        let andor = showItem(user: adaID, show: 1)
        let model = makeModel()

        await model.toggle(.fire, on: andor)
        #expect(model.mine(on: andor) == .fire)
        await model.toggle(.clap, on: andor)
        #expect(model.tallies(for: andor) == [ReactionTally(emoji: .clap, count: 1, includesMe: true)])
        #expect(backend.reacted.map(\.emoji) == [.fire, .clap])

        await model.toggle(.clap, on: andor)
        #expect(model.mine(on: andor) == nil)
        #expect(backend.removed == [andor.reactionTarget])
    }

    @Test func aFailedSavePutsTheReactionsBackAndSaysWhy() async {
        let andor = showItem(user: adaID, show: 1)
        let model = makeModel()
        backend.failure = TestError()

        await model.toggle(.wow, on: andor)
        #expect(model.mine(on: andor) == nil)
        #expect(model.errorMessage == DataError.message(for: TestError()))
        model.dismissError()
        #expect(model.errorMessage == nil)
    }

    @Test func membersCannotReactToWhatTheyDidThemselves() async {
        let mine = showItem(user: me, show: 1)
        let model = makeModel()

        #expect(!model.canReact(to: mine))
        #expect(model.canReact(to: showItem(user: adaID, show: 1)))
        await model.toggle(.heart, on: mine)
        #expect(backend.reacted.isEmpty)
        #expect(model.tallies(for: mine).isEmpty)
    }
}
