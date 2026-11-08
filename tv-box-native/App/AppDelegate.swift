import os
import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxNotifications
import UIKit
import UserNotifications

/// Owns the app's services and receives what only an app delegate can: the APNs token and push taps.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    let environment = AppEnvironment()
    private let logger = Logger(subsystem: AppLog.subsystem, category: AppLog.push)

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Task { await environment.push.received(deviceToken: deviceToken) }
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: any Error) {
        logger.error("APNs registration failed: \(error.localizedDescription, privacy: .public)")
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        await pushArrived()
        return [.banner, .list, .sound, .badge]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        await openNotifications()
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, openSettingsFor notification: UNNotification?) {
        Task { await openSettings() }
    }

    private func pushArrived() async {
        guard case .ready(let user) = environment.authModel.phase else { return }
        await environment.notifications.refreshCount(userID: user.id)
    }

    private func openNotifications() {
        environment.routes.showingSettings = false
        environment.routes.showingNotifications = true
    }

    private func openSettings() {
        environment.routes.showingNotifications = false
        environment.routes.showingSettings = true
    }
}
