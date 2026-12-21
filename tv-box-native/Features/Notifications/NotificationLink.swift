import Foundation
import TVBoxNotifications

/// The page a notification is about: the show someone rated or finished, or the person who followed.
enum NotificationLink: Equatable {
    case show(ShowRoute)
    case member(username: String)
    /// The weekly digest of friends' week, or a friend's reaction, which open Activity.
    case activity

    /// Read from a push's payload, which names the show by ID and the person by username.
    init?(payload: NotificationPayload) {
        if payload.opensActivity {
            self = .activity
        } else if let showID = payload.showID {
            self = .show(ShowRoute(id: showID, name: payload.showName ?? "", posterPath: payload.posterPath))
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
