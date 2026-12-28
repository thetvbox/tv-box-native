import Foundation
import TVBoxData

/// The parts of a push's payload the app reads, taken out where the push arrives, off the main actor.
public nonisolated struct NotificationPayload: Sendable {
    public let showID: Int?
    public let showName: String?
    public let posterPath: String?
    public let actor: String?
    /// Whether the push is about the feed itself, the Sunday digest or a friend's reaction, so it opens Activity.
    public let opensActivity: Bool
    /// Whether it's an alert this phone set for itself, so it opens Home, on the show it names if there's one.
    public let opensHome: Bool
    /// Whether someone is asking to follow the member, so it opens Follow Requests.
    public let isFollowRequest: Bool
    /// Whether the push changes who follows whom, so those are read again.
    public let isAboutFollowing: Bool

    public init(userInfo: [AnyHashable: Any]) {
        showID = userInfo[NotificationsConstants.Payload.showID] as? Int
        showName = userInfo[NotificationsConstants.Payload.showName] as? String
        posterPath = userInfo[NotificationsConstants.Payload.posterPath] as? String
        actor = userInfo[NotificationsConstants.Payload.actor] as? String
        let kind = userInfo[NotificationsConstants.Payload.kind] as? String
        opensActivity = kind == NotificationsConstants.Payload.weeklyDigest || kind == NotificationsConstants.Payload.reaction
        opensHome = kind == NotificationsConstants.Payload.newEpisode || kind == NotificationsConstants.Payload.firstShow
        isFollowRequest = kind == NotificationsConstants.Payload.followRequest
        isAboutFollowing = kind.map(NotificationsConstants.Payload.people.contains) ?? false
    }

    /// A payload the way the send-apns function writes one about a show, for UI tests that deliver it as a local notification.
    public static func userInfo(show: ShowRef, actor: String) -> [AnyHashable: Any] {
        [
            NotificationsConstants.Payload.showID: show.id,
            NotificationsConstants.Payload.showName: show.name,
            NotificationsConstants.Payload.actor: actor
        ]
    }

    /// A payload the way the send-apns function writes one about someone asking to follow, for the UI test that answers it.
    public static func followRequestUserInfo(actor: String) -> [AnyHashable: Any] {
        [NotificationsConstants.Payload.kind: NotificationsConstants.Payload.followRequest, NotificationsConstants.Payload.actor: actor]
    }

    /// A payload the way this phone writes one about a show's new episode, which the UI test's stand-in alert shares.
    public static func newEpisodeUserInfo(show: ShowRef?) -> [AnyHashable: Any] {
        alertUserInfo(kind: NotificationsConstants.Payload.newEpisode, show: show)
    }

    static func alertUserInfo(kind: String, show: ShowRef?) -> [AnyHashable: Any] {
        var info: [AnyHashable: Any] = [NotificationsConstants.Payload.kind: kind]
        info[NotificationsConstants.Payload.showID] = show?.id
        info[NotificationsConstants.Payload.showName] = show?.name
        info[NotificationsConstants.Payload.posterPath] = show?.posterPath
        return info
    }

    /// A payload the way the weekly-digest function writes one, for the UI test that taps it.
    public static var weeklyDigestUserInfo: [AnyHashable: Any] {
        [NotificationsConstants.Payload.kind: NotificationsConstants.Payload.weeklyDigest]
    }

    /// The show a push is about, when it names one.
    public var show: ShowRef? {
        guard let showID, let showName else { return nil }
        return ShowRef(id: showID, name: showName, posterPath: posterPath)
    }
}
