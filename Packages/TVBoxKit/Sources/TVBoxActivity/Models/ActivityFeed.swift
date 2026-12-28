import Foundation
import TVBoxData

/// What Activity shows, worked out once and reused until something it depends on changes.
nonisolated struct ActivityFeed {
    /// Everything the feed depends on; a change to any of them works the feed out again.
    struct Inputs: Equatable {
        // periphery:ignore - compared when the inputs are
        let snapshotVersion: Int
        let kind: ActivityKind
        let following: Set<UUID>
    }

    let scopedFeed: [ActivityFeedItem]
    let days: [ActivityDay]
    /// Every item shown, in order.
    let itemIDs: [ActivityFeedItem.ID]
    let watching: [FriendWatching]
    let kinds: [ActivityKind]
    let isEmpty: Bool
    /// The kind picked, or everything once there's none of it left.
    let kind: ActivityKind

    init(snapshot: ActivitySnapshot, inputs: Inputs, userID: UUID, calendar: Calendar) {
        let inScope = inputs.following.contains
        // Someone a friend followed is named only when the member may look at them too.
        let isShown = Set(snapshot.members.filter(\.isOpen).map(\.id)).union(inputs.following).union([userID]).contains
        let feed = GroupActivity.feed(
            showEvents: snapshot.events.filter { inScope($0.userID) },
            followEvents: snapshot.followEvents.filter { inScope($0.followerID) && isShown($0.followedID) }
        )
        scopedFeed = feed
        watching = FriendWatching.group(snapshot.watching.filter { $0.userID != userID && inScope($0.userID) })
        isEmpty = feed.isEmpty && watching.isEmpty
        kinds = ActivityKind.allCases.filter { kind in kind == .everything || feed.contains(where: kind.includes) }
        kind = kinds.contains(inputs.kind) ? inputs.kind : .everything
        days = ActivityDay.group(feed.filter(kind.includes), calendar: calendar)
        itemIDs = days.flatMap(\.items).map(\.id)
    }
}
