import Foundation
import TVBoxData
import UserNotifications

/// Puts the show's poster on a push, so it shows beside the text and fills the expanded notification.
public nonisolated enum PosterAttachment {
    /// The poster a push's payload names, at a size Notification Center shows crisply.
    public static func url(from userInfo: [AnyHashable: Any]) -> URL? {
        TmdbImage.poster(userInfo[NotificationsConstants.Payload.posterPath] as? String, size: .w500)
    }

    /// Moves a downloaded poster where the system can take it and wraps it as the push's attachment.
    public static func attachment(from download: URL) -> UNNotificationAttachment? {
        let file = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString)
            .appendingPathExtension(NotificationsConstants.posterExtension)
        guard (try? FileManager.default.moveItem(at: download, to: file)) != nil else { return nil }
        return try? UNNotificationAttachment(identifier: NotificationsConstants.posterAttachment, url: file)
    }
}
