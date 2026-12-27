import Foundation
import TVBoxData

/// Everything the feed is built from: the people followed, who did what with which show, who they follow, and what they're watching.
nonisolated struct ActivitySnapshot: Sendable {
    var members: [Member] = []
    var events: [GroupActivityEvent] = []
    var followEvents: [FollowActivityEvent] = []
    var watching: [FriendWatchingEntry] = []

    /// Reads the rows of the people followed at once and builds the feed from them; following nobody reads only who's known.
    static func load(from services: ActivityServices, following: [UUID]) async throws -> ActivitySnapshot {
        async let members = services.members.fetchAll()
        async let ratings = services.ratings.fetch(ofMembers: following)
        async let summaries = services.watched.fetchShowSummaries(ofMembers: following)
        async let seasonRatings = services.seasonRatings.fetch(ofMembers: following)
        async let started = services.started.fetch(ofMembers: following)
        async let dismissed = services.dismissed.fetch(ofMembers: following)
        async let dropped = services.dropped.fetch(ofMembers: following)
        async let follows = services.follows.fetchFollowing(ofMembers: following)
        let group = try await GroupRows(
            members: members, ratings: ratings, summaries: summaries, seasonRatings: seasonRatings,
            started: started, dismissed: dismissed, dropped: dropped, follows: follows
        )
        return ActivitySnapshot(group)
    }

    private init(_ rows: GroupRows) {
        members = rows.members
        let usernames = Dictionary(rows.members.map { ($0.id, $0.username) }) { first, _ in first }
        events = GroupActivity.events(
            ratings: rows.ratings, summaries: rows.summaries, seasonRatings: rows.seasonRatings, usernames: usernames
        )
        followEvents = GroupActivity.followEvents(rows.follows, usernames: usernames)
        watching = GroupActivity.friendsWatching(
            ratings: rows.ratings, summaries: rows.summaries, started: rows.started,
            dismissed: rows.dismissed, dropped: rows.dropped, usernames: usernames
        )
    }

    init() {}
}

/// The rows one load reads.
private nonisolated struct GroupRows {
    let members: [Member]
    let ratings: [WithUser<ShowRating>]
    let summaries: [ShowWatchSummary]
    let seasonRatings: [WithUser<SeasonRating>]
    let started: [WithUser<ShowStarted>]
    let dismissed: [WithUser<ShowDismissed>]
    let dropped: [WithUser<ShowDropped>]
    let follows: [Follow]
}
