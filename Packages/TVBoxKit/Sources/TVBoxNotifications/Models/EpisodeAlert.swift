import Foundation
import TVBoxData
import UserNotifications

/// One notification this phone sets for itself: a day's new episodes, or a nudge to add a first show.
public nonisolated struct EpisodeAlert: Identifiable, Equatable, Sendable {
    public let id: String
    let title: String
    let body: String
    /// When it arrives, on the phone's own clock wherever it is by then.
    let fires: DateComponents
    /// The show it's about, when it's about one.
    public let show: ShowRef?
    let kind: String

    /// Changes whenever anything the member would see does.
    var fingerprint: String {
        let time = [fires.year, fires.month, fires.day, fires.hour, fires.minute].map { String($0 ?? 0) }
        return ([title, body, show?.posterPath ?? ""] + time).joined(separator: "|")
    }

    /// That fingerprint once its poster is on it.
    var posterFingerprint: String { fingerprint + NotificationsConstants.Alerts.posterMark }

    private var content: UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.threadIdentifier = NotificationsConstants.Alerts.thread
        content.userInfo = userInfo
        return content
    }

    public var request: UNNotificationRequest {
        UNNotificationRequest(identifier: id, content: content, trigger: trigger)
    }

    /// The same alert with a poster on it.
    public func request(with poster: UNNotificationAttachment) -> UNNotificationRequest {
        let content = content
        content.attachments = [poster]
        content.userInfo[NotificationsConstants.Payload.fingerprint] = posterFingerprint
        return UNNotificationRequest(identifier: id, content: content, trigger: trigger)
    }

    private var trigger: UNCalendarNotificationTrigger {
        var components = fires
        components.calendar = Calendar(identifier: .gregorian)
        return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    }

    private var userInfo: [AnyHashable: Any] {
        var info = NotificationPayload.alertUserInfo(kind: kind, show: show)
        info[NotificationsConstants.Payload.fingerprint] = fingerprint
        return info
    }

    /// The fingerprint of an alert waiting in iOS, or nil for a notification that isn't one.
    public static func fingerprint(of request: UNNotificationRequest) -> String? {
        guard isAlert(request.identifier) else { return nil }
        return request.content.userInfo[NotificationsConstants.Payload.fingerprint] as? String ?? ""
    }

    public static func isAlert(_ id: String) -> Bool {
        id.hasPrefix(NotificationsConstants.Alerts.idPrefix)
    }
}
