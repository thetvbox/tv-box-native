import Foundation
import UserNotifications

/// The kinds of push the server sends and the buttons each offers when it's pressed or pulled down.
public nonisolated enum PushCategory {
    public static let follow = "follow"
    public static let show = "show"
    public static let followRequest = "follow-request"
    /// News about someone that needs no answer, such as being let in.
    public static let person = "person"

    /// What the buttons on a push do; all run in the background without opening the app.
    public enum Action {
        public static let followBack = "follow-back"
        public static let addToWatchlist = "add-to-watchlist"
        public static let accept = "accept-request"
        public static let decline = "decline-request"
    }

    /// Registered as the app launches: Follow Back, Accept and Decline, and Add to Watchlist on a friend's rating or finish.
    public static var all: Set<UNNotificationCategory> {
        [
            category(follow, [
                action(Action.followBack, String(localized: "Follow Back", bundle: .module), NotificationsConstants.Symbol.followBack)
            ]),
            category(followRequest, [
                action(Action.accept, String(localized: "Accept", bundle: .module), NotificationsConstants.Symbol.accept),
                action(Action.decline, String(localized: "Decline", bundle: .module), NotificationsConstants.Symbol.decline, .destructive)
            ]),
            category(person, []),
            category(show, [
                action(
                    Action.addToWatchlist, String(localized: "Add to Watchlist", bundle: .module),
                    NotificationsConstants.Symbol.addToWatchlist
                )
            ])
        ]
    }

    private static func category(_ identifier: String, _ actions: [UNNotificationAction]) -> UNNotificationCategory {
        UNNotificationCategory(identifier: identifier, actions: actions, intentIdentifiers: [])
    }

    private static func action(
        _ identifier: String, _ title: String, _ symbol: String, _ options: UNNotificationActionOptions = []
    ) -> UNNotificationAction {
        UNNotificationAction(
            identifier: identifier, title: title, options: options, icon: UNNotificationActionIcon(systemImageName: symbol)
        )
    }
}
