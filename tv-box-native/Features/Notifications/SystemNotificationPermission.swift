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

    func requestQuietDelivery() async -> PushAuthorization {
        await request(Self.alerts.union(.provisional))
    }

    func requestAlerts() async -> PushAuthorization {
        await request(Self.alerts)
    }

    private func request(_ options: UNAuthorizationOptions) async -> PushAuthorization {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: options)
        return await status()
    }
}
