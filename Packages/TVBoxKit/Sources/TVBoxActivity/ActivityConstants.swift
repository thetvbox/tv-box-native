import Foundation

/// The keys Activity keeps on the device, and how it paces live updates.
nonisolated enum ActivityConstants {
    /// How long to wait after a change before reading the group again, so a whole season marked at once reads once.
    static let changeSettleSeconds = 1.5
    static let changeSettle = Duration.seconds(changeSettleSeconds)

    /// When the member last looked at Activity, kept per member.
    static func lastSeenKey(for userID: UUID) -> String {
        "activity.lastSeen.\(userID.uuidString)"
    }
}
