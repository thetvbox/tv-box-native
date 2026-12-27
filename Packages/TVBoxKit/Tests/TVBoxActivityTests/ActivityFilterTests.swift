import Foundation
import Testing
@testable import TVBoxActivity
import TVBoxData
import TVBoxTestSupport

extension ActivityModelTests {
    @Test func aKindOfActivityShowsOnlyThatAndIsOfferedOnlyWhenThereIsSome() async throws {
        let model = await modelFollowingBoth()
        #expect(model.kinds == ActivityKind.allCases)

        model.choose(kind: .rated)
        #expect(showNames(model) == ["Andor", "Severance"])
        #expect(model.watching.count == 2, "what they're watching isn't part of it")
        model.choose(kind: .followed)
        #expect(showNames(model).isEmpty)
        #expect(model.itemIDs.count == 1)
        model.choose(kind: .finished)
        #expect(showNames(model) == ["Lost"])
        #expect(model.kind.id == .finished)

        await model.unfollow(try #require(model.member(adaID)))
        #expect(model.kinds == [.everything, .rated])
        #expect(model.kind == .everything, "Grace finished nothing, so the feed isn't left empty")
    }

    @Test func aFriendIsOnceInWatchingNowWithTheirLastWatchedShowFirst() async {
        started.rows.append(DataFixtures.started(user: graceID, show: 7, name: "Bluey", at: "2026-05-29T10:00:00Z"))
        let model = await modelFollowingBoth()

        #expect(model.watching.map(\.id) == [graceID, adaID])
        #expect(model.watching.first?.latest.activity.showName == "The Bear")
        #expect(model.watching.first?.others.map(\.activity.showName) == ["Bluey"])
        #expect(model.watching.first?.entries.count == 2)
    }

    @Test func aFriendHasOneCardADayHoweverMuchTheyDid() async throws {
        ratings.rows += (10..<16).map { show in
            DataFixtures.showRating(user: graceID, show: show, name: "Show \(show)", rating: 4, at: "2026-06-01T07:00:00Z")
        }
        ratings.rows.append(DataFixtures.showRating(user: adaID, show: 20, name: "Bluey", rating: 5, at: "2026-06-01T09:00:00Z"))
        let model = await modelFollowingBoth()

        let today = try #require(model.days.first)
        #expect(today.friends.map(\.actorID) == [graceID, adaID], "whoever did something last first")
        #expect(today.friends.first?.items.count == 7)
        #expect(today.friends.first?.highlights.count == ActivityConstants.dayHighlights)
        #expect(today.friends.last?.highlights.count == 2)
        #expect(Set(model.days.flatMap(\.friends).map(\.id)).count == model.days.flatMap(\.friends).count)
    }

    @Test func aDayNeverHidesOnlyOneThing() {
        let strangers = (0..<5).map { _ in UUID() }
        let names = Dictionary(uniqueKeysWithValues: strangers.map { ($0, "someone") } + [(graceID, "grace")])
        let edges = strangers.map { DataFixtures.follow(follower: graceID, followed: $0) }
        let follows = GroupActivity.followEvents(edges, usernames: names).map(ActivityFeedItem.follow)
        #expect(ActivityDay(day: now, items: Array(follows.prefix(4))).friends.first?.highlights.count == 4)
        #expect(ActivityDay(day: nil, items: follows).friends.first?.highlights.count == ActivityConstants.dayHighlights)
    }
}
