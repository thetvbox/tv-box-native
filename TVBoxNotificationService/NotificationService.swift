import Foundation
import Synchronization
import TVBoxNotifications
import UserNotifications

/// Adds the show's poster to a push before it shows; if the poster can't load in time, the plain push shows instead.
final class NotificationService: UNNotificationServiceExtension {
    private var delivery: Delivery?

    override func didReceive(
        _ request: UNNotificationRequest,
        withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
    ) {
        let content = request.content.mutableCopy() as? UNMutableNotificationContent ?? UNMutableNotificationContent()
        let delivery = Delivery(content: content, handler: contentHandler)
        self.delivery = delivery
        guard let url = PosterAttachment.url(from: request.content.userInfo) else { return delivery.deliver(nil) }
        Task {
            let download = try? await URLSession.shared.download(from: url).0
            delivery.deliver(download.flatMap(PosterAttachment.attachment(from:)))
        }
    }

    override func serviceExtensionTimeWillExpire() {
        delivery?.deliver(nil)
    }
}

/// Hands the push back exactly once, whether the poster or the deadline comes first; the lock makes that safe across threads.
private final class Delivery: @unchecked Sendable {
    private let content: UNMutableNotificationContent
    private let handler: (UNNotificationContent) -> Void
    private let delivered = Mutex(false)

    init(content: UNMutableNotificationContent, handler: @escaping (UNNotificationContent) -> Void) {
        self.content = content
        self.handler = handler
    }

    func deliver(_ poster: UNNotificationAttachment?) {
        let first = delivered.withLock { done in
            defer { done = true }
            return !done
        }
        guard first else { return }
        if let poster { content.attachments = [poster] }
        handler(content)
    }
}
