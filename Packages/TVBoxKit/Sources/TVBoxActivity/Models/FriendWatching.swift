import Foundation
import TVBoxData

/// What one friend is partway through, the show they watched last first.
public nonisolated struct FriendWatching: Identifiable, Equatable, Sendable {
    public let userID: UUID
    public let latest: FriendWatchingEntry
    public let others: [FriendWatchingEntry]

    public var id: UUID { userID }

    public var entries: [FriendWatchingEntry] { [latest] + others }

    /// The shows gathered by friend, whoever watched something last first; the shows come newest first.
    static func group(_ entries: [FriendWatchingEntry]) -> [FriendWatching] {
        let byFriend = Dictionary(grouping: entries, by: \.userID)
        var seen = Set<UUID>()
        return entries.compactMap { latest in
            guard seen.insert(latest.userID).inserted else { return nil }
            return FriendWatching(userID: latest.userID, latest: latest, others: Array((byFriend[latest.userID] ?? []).dropFirst()))
        }
    }
}
