import Foundation

/// One entry in the group feed: a member finished or rated a show, or rated a season.
public nonisolated struct GroupActivityEvent: Identifiable, Equatable, Sendable {
    public let id: String
    public let userID: UUID
    public let username: String?
    public let showID: Int
    public let showName: String
    public let showPosterPath: String?
    public let rating: Double?
    public let finished: Bool
    public let episodeCount: Int?
    public let seasonNumber: Int?
    public let at: Date
    public let atUnknown: Bool
}

/// A member's in-progress show, for "who's watching what right now".
public nonisolated struct FriendWatchingEntry: Identifiable, Equatable, Sendable {
    public let userID: UUID
    public let username: String?
    public let activity: ShowActivity

    public var id: String {
        "\(userID.uuidString)-\(activity.showID)"
    }
}

/// One member following another.
public nonisolated struct FollowActivityEvent: Identifiable, Equatable, Sendable {
    public let id: String
    public let followerID: UUID
    public let followerUsername: String
    public let followedID: UUID
    public let followedUsername: String
    public let at: Date
}

public nonisolated enum ActivityFeedItem: Identifiable, Equatable, Sendable {
    case show(GroupActivityEvent)
    case follow(FollowActivityEvent)

    public var id: String {
        switch self {
        case .show(let event): event.id
        case .follow(let event): event.id
        }
    }

    public var at: Date {
        switch self {
        case .show(let event): event.at
        case .follow(let event): event.at
        }
    }
}

/// Builds the group-wide feeds from every member's rows.
public nonisolated enum GroupActivity {
    /// Who finished or rated what, newest first, from every member's per-show watch totals.
    public static func events(
        ratings: [WithUser<ShowRating>],
        summaries: [ShowWatchSummary],
        seasonRatings: [WithUser<SeasonRating>] = [],
        usernames: [UUID: String] = [:]
    ) -> [GroupActivityEvent] {
        var index = MemberRowsIndex(usernames: usernames)
        ratings.forEach { index.add($0) }
        summaries.forEach { index.add($0) }

        let showEvents = index.ordered.flatMap { member in
            ShowActivityFilters.watchHistory(member.rows.activities).compactMap {
                showEvent($0, userID: member.id, username: member.rows.username)
            }
        }
        let seasonEvents = seasonRatings.map { seasonEvent($0, usernames: usernames) }
        return (showEvents + seasonEvents).sorted { $0.at > $1.at }
    }

    /// Each member's in-progress shows, most recently active first.
    public static func friendsWatching(
        ratings: [WithUser<ShowRating>],
        summaries: [ShowWatchSummary],
        started: [WithUser<ShowStarted>],
        dismissed: [WithUser<ShowDismissed>],
        dropped: [WithUser<ShowDropped>],
        usernames: [UUID: String] = [:]
    ) -> [FriendWatchingEntry] {
        var index = MemberRowsIndex(usernames: usernames)
        ratings.forEach { index.add($0) }
        summaries.forEach { index.add($0) }
        started.forEach { index.add($0) }
        dismissed.forEach { index.add($0) }
        dropped.forEach { index.add($0) }

        return index.ordered
            .flatMap { member in
                ShowActivityFilters.nowWatching(member.rows.activities).map {
                    FriendWatchingEntry(userID: member.id, username: member.rows.username, activity: $0)
                }
            }
            .compactMap { entry in entry.activity.latestProgressAt.map { (entry, $0) } }
            .sorted { $0.1 > $1.1 }
            .map(\.0)
    }

    /// Follow edges as feed events, skipping edges whose usernames are unknown.
    public static func followEvents(_ follows: [Follow], usernames: [UUID: String]) -> [FollowActivityEvent] {
        follows.compactMap { follow in
            guard let follower = usernames[follow.followerID], let followed = usernames[follow.followedID] else { return nil }
            return FollowActivityEvent(
                id: "follow-\(follow.id.uuidString)",
                followerID: follow.followerID,
                followerUsername: follower,
                followedID: follow.followedID,
                followedUsername: followed,
                at: follow.createdAt
            )
        }
    }

    /// Show events and follow events merged into one feed, newest first.
    public static func feed(showEvents: [GroupActivityEvent], followEvents: [FollowActivityEvent]) -> [ActivityFeedItem] {
        (showEvents.map(ActivityFeedItem.show) + followEvents.map(ActivityFeedItem.follow)).sorted { $0.at > $1.at }
    }

    private static func showEvent(_ activity: ShowActivity, userID: UUID, username: String?) -> GroupActivityEvent? {
        (activity.finishedAt ?? activity.ratedAt).map { at in
            GroupActivityEvent(
                id: "\(userID.uuidString)-\(activity.showID)",
                userID: userID,
                username: username,
                showID: activity.showID,
                showName: activity.showName,
                showPosterPath: activity.showPosterPath,
                rating: activity.rating,
                finished: activity.finished,
                episodeCount: activity.finished ? activity.totalEpisodes : nil,
                seasonNumber: nil,
                at: at,
                atUnknown: activity.finished && activity.finishedAtUnknown
            )
        }
    }

    private static func seasonEvent(_ item: WithUser<SeasonRating>, usernames: [UUID: String]) -> GroupActivityEvent {
        let rating = item.row
        return GroupActivityEvent(
            id: "\(rating.userID.uuidString)-\(rating.showID)-season-\(rating.seasonNumber)",
            userID: rating.userID,
            username: item.username ?? usernames[rating.userID],
            showID: rating.showID,
            showName: rating.showName,
            showPosterPath: rating.showPosterPath,
            rating: rating.rating,
            finished: false,
            episodeCount: nil,
            seasonNumber: rating.seasonNumber,
            at: rating.ratedAt,
            atUnknown: false
        )
    }
}
