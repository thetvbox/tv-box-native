import TVBoxNotifications
import UserNotifications

/// The app icon badge through the notification center; it only shows once the person allows badges.
nonisolated struct NotificationCenterBadge: AppBadge {
    func setCount(_ count: Int) async {
        try? await UNUserNotificationCenter.current().setBadgeCount(count)
    }
}
