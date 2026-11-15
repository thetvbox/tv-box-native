import Foundation
import UserNotifications

/// The kinds of push the server sends and the buttons each offers when it's pressed or pulled down.
public nonisolated enum PushCategory {
    public static let follow = "follow"
    public static let show = "show"

    /// What the buttons on a push do; both run in the background without opening the app.
    public enum Action {
        public static let followBack = "follow-back"
        public static let addToWatchlist = "add-to-watchlist"
    }

    /// Registered as the app launches: Follow Back on a new follower, Add to Watchlist on a friend's rating or finish.
    public static var all: Set<UNNotificationCategory> {
        [
            UNNotificationCategory(
                identifier: follow,
                actions: [
                    UNNotificationAction(
                        identifier: Action.followBack,
                        title: String(localized: "Follow Back", bundle: .module),
                        icon: UNNotificationActionIcon(systemImageName: NotificationsConstants.Symbol.followBack)
                    )
                ],
                intentIdentifiers: []
            ),
            UNNotificationCategory(
                identifier: show,
                actions: [
                    UNNotificationAction(
                        identifier: Action.addToWatchlist,
                        title: String(localized: "Add to Watchlist", bundle: .module),
                        icon: UNNotificationActionIcon(systemImageName: NotificationsConstants.Symbol.addToWatchlist)
                    )
                ],
                intentIdentifiers: []
            )
        ]
    }
}
