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
        UNUserNotificationCenter.current().setNotificationCategories(PushCategory.all)
        if environment.isOffline {
            // UI tests skip UIKit's transition animations, so pushes and sheets settle at once and no test waits on them.
            UIView.setAnimationsEnabled(false)
            Task { await OfflineLocalPush.scheduleIfAsked() }
        } else {
            // UI tests leave Siri, Spotlight, and the widgets unanswered, so the system asking for the shows never reloads Home mid-test.
            WatchNextRegistry.register(AppWatchNext(environment: environment))
        }
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Task { await environment.push.received(deviceToken: deviceToken) }
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: any Error) {
        logger.error("APNs registration failed: \(error.localizedDescription, privacy: .public)")
    }

    // Main-actor, not nonisolated: iOS takes these answers only on the main thread, and one from elsewhere closed the app.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        await pushArrived()
        return [.banner, .list, .sound, .badge]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let payload = NotificationPayload(userInfo: response.notification.request.content.userInfo)
        switch response.actionIdentifier {
        case PushCategory.Action.followBack: await followBack(payload.actor)
        case PushCategory.Action.addToWatchlist: await addToWatchlist(payload.show)
        default: await openNotification(NotificationLink(payload: payload))
        }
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
        case .activity:
            environment.routes.openActivity()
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

    /// Follows the person who followed, straight from the push, without opening the app.
    private func followBack(_ username: String?) async {
        guard let user = await signedInUser(), let username else { return }
        let directory = environment.data.members.directory(for: user.id)
        await directory.load()
        guard let member = directory.members.first(where: { $0.username == username }), !directory.isFollowing(member) else { return }
        await directory.follow(member)
    }

    /// Saves the show a friend rated or finished to the watchlist, straight from the push.
    private func addToWatchlist(_ show: ShowRef?) async {
        guard let user = await signedInUser(), let show else { return }
        let library = environment.data.members.library(for: user.id)
        await library.loadStatuses()
        guard !library.watchlist.rows.contains(where: { $0.showID == show.id }) else { return }
        _ = await library.watchlist.save(WatchlistItem.draft(userID: user.id, show: show, at: .now))
    }

    /// The member, once a session launched in the background for a push button has been read.
    private func signedInUser() async -> AppUser? {
        if environment.authModel.phase == .loading { await environment.authModel.resolveAccount() }
        guard case .ready(let user) = environment.authModel.phase else { return nil }
        return user
    }

    private func openSettings() {
        environment.routes.showingNotifications = false
        environment.routes.showingSettings = true
    }
}
