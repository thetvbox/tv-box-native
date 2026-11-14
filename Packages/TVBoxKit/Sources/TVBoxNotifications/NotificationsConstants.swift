import Foundation

/// Fetch sizes, storage keys, and table and column names of notifications and pushes.
nonisolated enum NotificationsConstants {
    static let fetchLimit = 30
    static let staleSeenInterval: TimeInterval = 86_400
    static let alertsRequestedKey = "tvbox.notifications.alertsRequested"
    static let hexByteFormat = "%02x"
    static let previousDay = -1
    static let offlineFaultKind = "Notifications"

    nonisolated enum Offline {
        static let actor = "ada"
        static let showID = 95_396
        static let showName = "Severance"
        static let rating = 4.5
    }

    nonisolated enum Schema {
        static let table = "notifications"
        static let id = "id"
        static let userID = "user_id"
        static let createdAt = "created_at"
        static let seenAt = "seen_at"
        static let all = "*"
        static let isOperator = "is"
        static let isNotOperator = "not.is"
        static let null = "null"
        static let devicesTable = "apns_devices"
        static let token = "token"
        static let registerDevice = "register_apns_device"
        static let tokenParam = "p_token"
        static let environmentParam = "p_environment"
    }
}
