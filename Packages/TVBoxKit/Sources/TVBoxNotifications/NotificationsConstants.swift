import Foundation

/// Fetch sizes, storage keys, and table and column names of notifications and pushes.
nonisolated enum NotificationsConstants {
    static let fetchLimit = 30
    /// How long a saved push token is taken as still saved, since iOS hands over the same one each time the app comes forward.
    static let tokenSavedInterval: TimeInterval = 3_600
    static let staleSeenInterval: TimeInterval = 86_400
    static let alertsRequestedKey = "tvbox.notifications.alertsRequested"
    /// Set while quiet delivery is only for this phone's own alerts, so no token is saved for someone who never turned pushes on.
    static let quietForAlertsKey = "tvbox.notifications.quietForAlerts"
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
        static let newEpisode = "new_episode"
        static let firstShow = "first_show"
        static let fingerprint = "fingerprint"
        static let people = ["follow", followRequest, "follow_accepted"]
    }

    /// The alerts this phone schedules for itself.
    nonisolated enum Alerts {
        static let isOnKey = "tvbox.alerts.newEpisodes"
        static let minutesKey = "tvbox.alerts.minutes"
        static let firstShowKeyPrefix = "tvbox.alerts.firstShow."
        static let idPrefix = "tvbox.alert."
        static let firstShowID = idPrefix + "first-show"
        static let thread = "new-episodes"
        static let minutesPerHour = 60
        private static let usualHour = 18
        /// Six in the evening, when people choose what to watch.
        static let usualMinutes = usualHour * minutesPerHour
        /// Eight weeks of days, inside the 64 notifications iOS keeps waiting for one app.
        static let daysAhead = 56
        static let daysBeforeFirstShow = 2
        /// How many of the nearest alerts carry a poster; the rest get theirs as the app is opened again.
        static let posters = 10
        static let posterMark = "|with-poster"
        static let showsNamed = 3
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
