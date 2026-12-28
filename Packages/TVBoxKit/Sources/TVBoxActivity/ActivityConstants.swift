import Foundation

/// The keys Activity keeps on the device, and how it paces live updates.
nonisolated enum ActivityConstants {
    /// How long to wait after a change before reading the group again, so a whole season marked at once reads once.
    static let changeSettleSeconds = 1.5
    static let changeSettle = Duration.seconds(changeSettleSeconds)
    /// The most reactions read at once, far more than the feed's entries can hold.
    static let reactionLimit = 2000
    /// How many things a friend did in a day show before asking for the rest.
    static let dayHighlights = 3

    /// When the member last looked at Activity, kept per member.
    static func lastSeenKey(for userID: UUID) -> String {
        "activity.lastSeen.\(userID.uuidString)"
    }
}
