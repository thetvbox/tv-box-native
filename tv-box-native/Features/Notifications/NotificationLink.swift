import Foundation
import TVBoxNotifications

/// The page a notification is about: the show someone rated or finished, or the person who followed.
enum NotificationLink: Equatable {
    case show(ShowRoute)
    case member(username: String)

    /// Read from a push's payload, which names the show by ID and the person by username.
    init?(payload: NotificationPayload) {
        if let showID = payload.showID {
            self = .show(ShowRoute(id: showID, name: "", posterPath: payload.posterPath))
        } else if let actor = payload.actor, !actor.isEmpty {
            self = .member(username: actor)
        } else {
            return nil
        }
    }

    /// Where a row in the notifications list opens.
    static func route(for notification: AppNotification) -> PeopleRoute {
        if let showID = notification.showID {
            return .show(ShowRoute(id: showID, name: notification.showName ?? "", posterPath: notification.showPosterPath))
        }
        return .member(MemberRoute(id: notification.actorID, username: notification.actorUsername))
    }
}

/// The parts of a push's payload the app reads, taken out where the push arrives, off the main actor.
nonisolated struct NotificationPayload: Sendable {
    let showID: Int?
    let posterPath: String?
    let actor: String?

    init(userInfo: [AnyHashable: Any]) {
        showID = userInfo[NotificationsViewConstants.Payload.showID] as? Int
        posterPath = userInfo[NotificationsViewConstants.Payload.posterPath] as? String
        actor = userInfo[NotificationsViewConstants.Payload.actor] as? String
    }
}
