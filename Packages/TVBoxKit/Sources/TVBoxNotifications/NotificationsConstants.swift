import Foundation

/// Fetch sizes, storage keys, and table and column names of notifications and pushes.
nonisolated enum NotificationsConstants {
    static let fetchLimit = 30
    static let staleSeenInterval: TimeInterval = 86_400
    static let alertsRequestedKey = "tvbox.notifications.alertsRequested"
    static let offlineFaultKind = "Notifications"
    static let posterExtension = "jpg"
    static let posterAttachment = "poster"

    /// The keys of a push's payload, as the send-apns function writes them.
    nonisolated enum Payload {
        static let showID = "show_id"
        static let showName = "show_name"
        static let posterPath = "poster_path"
        static let actor = "actor"
        static let kind = "type"
        static let weeklyDigest = "weekly_digest"
        static let reaction = "reaction"
        static let followRequest = "follow_request"
        static let people = ["follow", followRequest, "follow_accepted"]
    }

    nonisolated enum Symbol {
        static let followBack = "person.badge.plus"
        static let addToWatchlist = "bookmark"
        static let accept = "checkmark"
        static let decline = "xmark"
    }

    nonisolated enum Offline {
        static let actor = "ada"
        static let asker = "katherine"
        static let accepter = "linus"
        static let showID = 95_396
        static let showName = "Severance"
        static let rating = 4.5
        static let finishedShowID = 83_867
        static let finishedShowName = "Andor"
        static let finishedEpisodes = 12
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
        static let digestOptOuts = "weekly_digest_opt_outs"
        static let reactionOptOuts = "reaction_push_opt_outs"
        static let tokenParam = "p_token"
        static let environmentParam = "p_environment"
    }
}

/// Logger names of the notifications module.
nonisolated enum NotificationsLog {
    static let subsystem = "com.thetvbox.ios.notifications"
    static let category = "notifications"
    static let pushCategory = "push"
}
