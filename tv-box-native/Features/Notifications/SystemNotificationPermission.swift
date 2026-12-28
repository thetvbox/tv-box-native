import TVBoxNotifications
import UserNotifications

/// The notification permission through the notification center, with a link back from iOS Settings.
nonisolated struct SystemNotificationPermission: NotificationPermission {
    private static var alerts: UNAuthorizationOptions {
        [.alert, .badge, .sound, .providesAppNotificationSettings]
    }

    func status() async -> PushAuthorization {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined: return .notDetermined
        case .provisional: return .provisional
        case .authorized, .ephemeral: return .authorized
        case .denied: return .denied
        @unknown default: return .denied
        }
    }

    func requestAlerts() async -> PushAuthorization {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: Self.alerts)
        return await status()
    }

    func requestQuietDelivery() async -> PushAuthorization {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: Self.alerts.union(.provisional))
        return await status()
    }
}
