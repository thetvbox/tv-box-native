import Foundation

/// The keys Activity keeps on the device.
nonisolated enum ActivityConstants {
    /// When the member last looked at Activity, kept per member.
    static func lastSeenKey(for userID: UUID) -> String {
        "activity.lastSeen.\(userID.uuidString)"
    }
}
