import Foundation
import TVBoxData

/// Everything the group feed is built from: the members, who did what with which show, who follows whom, and who is watching what.
nonisolated struct ActivitySnapshot: Sendable {
    var members: [Member] = []
    var events: [GroupActivityEvent] = []
    var followEvents: [FollowActivityEvent] = []
    var watching: [FriendWatchingEntry] = []

    /// Reads every member's rows at once and builds the feeds from them.
    static func load(from services: ActivityServices) async throws -> ActivitySnapshot {
        let limit = DataLimits.groupActivityFetch
        async let members = services.members.fetchAll()
        async let ratings = services.ratings.fetchAllUsers(limit: limit)
        async let summaries = services.watched.fetchShowSummariesAllUsers(limit: limit)
        async let seasonRatings = services.seasonRatings.fetchRecentAllUsers(limit: limit)
        async let started = services.started.fetchAllUsers(limit: limit)
        async let dismissed = services.dismissed.fetchAllUsers(limit: limit)
        async let dropped = services.dropped.fetchAllUsers(limit: limit)
        async let follows = services.follows.fetchAll(limit: limit)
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

/// The group-wide rows one load reads.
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
