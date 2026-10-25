import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct GroupActivityTests {
    private let ada = DataFixtures.userID
    private let grace = DataFixtures.otherUserID

    private func rating(
        _ user: UUID,
        show: Int,
        rating: Double = 4,
        at: String = "2026-03-01T00:00:00Z",
        name: String = "grace"
    ) -> WithUser<ShowRating> {
        WithUser(row: DataFixtures.showRating(user: user, show: show, rating: rating, at: at), username: name)
    }

    private func watched(
        _ user: UUID,
        show: Int,
        episode: Int = 1,
        total: Int = 1,
        at: String = "2026-03-01T00:00:00Z",
        name: String = "grace"
    ) -> WithUser<EpisodeWatched> {
        WithUser(row: DataFixtures.episode(user: user, show: show, episode: episode, at: at, total: total), username: name)
    }

    @Test func aFinishedShowIsAnEventWithItsEpisodeCount() throws {
        let events = GroupActivity.events(ratings: [], watched: [watched(grace, show: 1, total: 1)])

        let event = try #require(events.first)
        #expect(event.finished)
        #expect(event.episodeCount == 1)
        #expect(event.username == "grace")
        #expect(event.userID == grace)
        #expect(event.rating == nil)
        #expect(event.seasonNumber == nil)
        #expect(!event.atUnknown)
        #expect(event.id == "\(grace.uuidString)-1")
    }

    @Test func aRatedShowWithNoTrackingIsAnEvent() throws {
        let events = GroupActivity.events(ratings: [rating(grace, show: 1, rating: 5)], watched: [])

        let event = try #require(events.first)
        #expect(!event.finished)
        #expect(event.rating == 5)
        #expect(event.episodeCount == nil)
    }

    @Test func aShowStillInProgressIsNotAnEvent() {
        let events = GroupActivity.events(ratings: [rating(grace, show: 1)], watched: [watched(grace, show: 1, total: 5)])
        #expect(events.isEmpty)
    }

    @Test func finishingWithAnUnknownDateIsFlagged() throws {
        let row = WithUser(row: DataFixtures.episode(user: grace, show: 1, unknown: true, total: 1), username: "grace")
        let events = GroupActivity.events(ratings: [], watched: [row])
        #expect(try #require(events.first).atUnknown)
    }

    @Test func eventsAreKeptPerMemberAndSortedNewestFirst() {
        let events = GroupActivity.events(
            ratings: [rating(ada, show: 1, at: "2026-01-01T00:00:00Z", name: "ada"), rating(grace, show: 1, at: "2026-02-01T00:00:00Z")],
            watched: []
        )
        #expect(events.map(\.username) == ["grace", "ada"])
    }

    @Test func seasonRatingsJoinTheFeed() throws {
        let seasonRow = DataFixtures.seasonRating(user: ada, show: 7, season: 2, rating: 3.5, at: "2026-05-01T00:00:00Z")
        let season = WithUser(row: seasonRow, username: "ada")
        let ratings = [rating(grace, show: 1, at: "2026-03-01T00:00:00Z")]
        let events = GroupActivity.events(ratings: ratings, watched: [], seasonRatings: [season])

        #expect(events.map(\.showID) == [7, 1])
        let seasonEvent = try #require(events.first)
        #expect(seasonEvent.seasonNumber == 2)
        #expect(seasonEvent.rating == 3.5)
        #expect(!seasonEvent.finished)
        #expect(seasonEvent.id.hasSuffix("-season-2"))
    }

    @Test func friendsWatchingListsInProgressShowsNewestFirst() {
        let entries = GroupActivity.friendsWatching(
            ratings: [rating(ada, show: 1, rating: 5, name: "ada")],
            watched: [
                watched(ada, show: 1, total: 5, at: "2026-01-01T00:00:00Z", name: "ada"),
                watched(grace, show: 2, total: 5, at: "2026-02-01T00:00:00Z"),
                watched(grace, show: 3, total: 1, at: "2026-03-01T00:00:00Z")
            ],
            started: [WithUser(row: DataFixtures.started(user: ada, show: 4, at: "2026-01-15T00:00:00Z"), username: "ada")],
            dismissed: [],
            dropped: []
        )

        #expect(entries.map(\.activity.showID) == [2, 4, 1])
        #expect(entries.first?.username == "grace")
        #expect(entries.first?.id == "\(grace.uuidString)-2")
    }

    @Test func dismissedAndDroppedShowsAreLeftOut() {
        let entries = GroupActivity.friendsWatching(
            ratings: [],
            watched: [watched(grace, show: 1, total: 5), watched(grace, show: 2, total: 5)],
            started: [],
            dismissed: [WithUser(row: DataFixtures.dismissed(user: grace, show: 1), username: "grace")],
            dropped: [WithUser(row: DataFixtures.dropped(user: grace, show: 2), username: "grace")]
        )
        #expect(entries.isEmpty)
    }

    @Test func aMembersNameSticksOnceKnown() {
        let entries = GroupActivity.friendsWatching(
            ratings: [],
            watched: [
                watched(grace, show: 1, episode: 1, total: 5, name: "grace"),
                WithUser(row: DataFixtures.episode(user: grace, show: 1, episode: 2, total: 5), username: nil)
            ],
            started: [],
            dismissed: [],
            dropped: []
        )
        #expect(entries.first?.username == "grace")
    }

    @Test func followEventsNeedBothUsernames() {
        let follows = [DataFixtures.follow(follower: ada, followed: grace), DataFixtures.follow(follower: ada, followed: UUID())]
        let events = GroupActivity.followEvents(follows, usernames: [ada: "ada", grace: "grace"])

        #expect(events.count == 1)
        #expect(events.first?.followerUsername == "ada")
        #expect(events.first?.followedUsername == "grace")
        #expect(events.first?.followerID == ada)
        #expect(events.first?.id.hasPrefix("follow-") == true)
    }

    @Test func followsWithAnUnknownFollowerAreSkipped() {
        let events = GroupActivity.followEvents([DataFixtures.follow(follower: UUID(), followed: grace)], usernames: [grace: "grace"])
        #expect(events.isEmpty)
    }

    @Test func theFeedMergesBothKindsNewestFirst() {
        let showEvents = GroupActivity.events(ratings: [rating(grace, show: 1, at: "2026-03-01T00:00:00Z")], watched: [])
        let followEvents = GroupActivity.followEvents(
            [DataFixtures.follow(follower: ada, followed: grace, at: "2026-04-01T00:00:00Z")],
            usernames: [ada: "ada", grace: "grace"]
        )

        let feed = GroupActivity.feed(showEvents: showEvents, followEvents: followEvents)

        #expect(feed.count == 2)
        if case .follow = feed[0] {} else { Issue.record("The follow should come first") }
        if case .show = feed[1] {} else { Issue.record("The show event should come second") }
        #expect(feed[0].at > feed[1].at)
        #expect(Set(feed.map(\.id)).count == 2)
    }
}
