import os
import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxData
import TVBoxIntents
import TVBoxNotifications
import TVBoxSocial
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
        WatchNextRegistry.register(AppWatchNext(environment: environment))
        // UI tests skip UIKit's transition animations, so pushes and sheets settle at once and each test spends no time waiting on them.
        if environment.isOffline { UIView.setAnimationsEnabled(false) }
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
        let payload = NotificationPayload(userInfo: response.notification.request.content.userInfo)
        await openNotification(NotificationLink(payload: payload))
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, openSettingsFor notification: UNNotification?) {
        Task { await openSettings() }
    }

    private func pushArrived() async {
        guard case .ready(let user) = environment.authModel.phase else { return }
        await environment.notifications.refreshCount(userID: user.id)
    }

    /// Opens the notifications, on the show or person the push is about when the app can tell which.
    private func openNotification(_ link: NotificationLink?) async {
        switch link {
        case .show(let show):
            environment.routes.openNotifications(at: .show(show))
        case .member(let username):
            environment.routes.openNotifications(at: await member(named: username).map(PeopleRoute.member))
        case nil:
            environment.routes.openNotifications()
        }
    }

    /// Pushes name a follower by username, so the directory supplies the ID their profile needs.
    private func member(named username: String) async -> MemberRoute? {
        guard case .ready(let user) = environment.authModel.phase else { return nil }
        let directory = environment.data.members.directory(for: user.id)
        await directory.load()
        return directory.members.first { $0.username == username }.map { MemberRoute(id: $0.id, username: $0.username) }
    }

    private func openSettings() {
        environment.routes.showingNotifications = false
        environment.routes.showingSettings = true
    }
}
