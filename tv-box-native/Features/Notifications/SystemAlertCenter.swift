import Foundation
import TVBoxNotifications
import UserNotifications

/// This phone's own alerts, kept by iOS until their time.
nonisolated struct SystemAlertCenter: AlertCenter {
    private var center: UNUserNotificationCenter { .current() }

    func waiting() async -> [String: String] {
        let requests = await center.pendingNotificationRequests()
        let known = requests.compactMap { request in EpisodeAlert.fingerprint(of: request).map { (request.identifier, $0) } }
        return Dictionary(known) { first, _ in first }
    }

    func schedule(_ alert: EpisodeAlert) async {
        try? await center.add(alert.request)
    }

    func addPoster(to alert: EpisodeAlert) async {
        guard let url = PosterAttachment.url(from: alert.request.content.userInfo) else { return }
        let request = URLRequest(url: url, timeoutInterval: NotificationsViewConstants.posterPatience)
        guard let download = try? await URLSession.shared.download(for: request).0,
              let poster = PosterAttachment.attachment(from: download), !Task.isCancelled else { return }
        try? await center.add(alert.request(with: poster))
    }

    func remove(_ ids: [String]) async {
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    func removeAll() async {
        center.removePendingNotificationRequests(withIdentifiers: Array(await waiting().keys))
        let shown = await center.deliveredNotifications().map(\.request.identifier)
        center.removeDeliveredNotifications(withIdentifiers: shown.filter(EpisodeAlert.isAlert))
    }
}
