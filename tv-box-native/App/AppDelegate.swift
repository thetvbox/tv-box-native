import os
import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxData
import TVBoxHome
import TVBoxIntents
import TVBoxNotifications
import TVBoxSocial
import UIKit
import UserNotifications

/// Owns the app's services and receives what only an app delegate can: the APNs token and push taps.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    let environment = AppEnvironment.forLaunch()
    private let logger = Logger(subsystem: AppLog.subsystem, category: AppLog.push)

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        UNUserNotificationCenter.current().setNotificationCategories(PushCategory.all)
        if environment.isOffline {
            // Skips UIKit's transition animations in UI tests.
            UIView.setAnimationsEnabled(false)
            Task { await OfflineLocalPush.scheduleIfAsked() }
        } else {
            // Lets Siri, Spotlight, and the widgets reach the member's shows.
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

    // Answers on the main actor, the only place iOS takes it.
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
        guard let user = await environment.authModel.signedInUser() else { return nil }
        let directory = environment.data.members.directory(for: user.id)
        return await member(named: username, in: directory).map { MemberRoute(id: $0.id, username: $0.username) }
    }

    private func member(named username: String, in directory: MembersModel) async -> Member? {
        await directory.load()
        return directory.members.first { $0.username == username }
    }

    /// Follows the person who followed, straight from the push, without opening the app.
    private func followBack(_ username: String?) async {
        guard let user = await environment.authModel.signedInUser(), let username else { return }
        let directory = environment.data.members.directory(for: user.id)
        guard let member = await member(named: username, in: directory) else {
            return await PushActionFailure.followBack.post(directory.loadError)
        }
        guard !directory.isFollowing(member) else { return }
        await directory.follow(member)
        guard let message = directory.saveError else { return }
        directory.dismissSaveError()
        await PushActionFailure.followBack.post(message)
    }

    /// Saves the show a friend rated or finished to the watchlist, straight from the push.
    private func addToWatchlist(_ show: ShowRef?) async {
        guard let user = await environment.authModel.signedInUser(), let show else { return }
        do {
            _ = try await environment.data.members.home(for: user.id).addToWatchlist(ShowEntity(show))
        } catch {
            environment.data.members.library(for: user.id).watchlist.dismissError()
            await PushActionFailure.addToWatchlist.post(error.localizedDescription)
        }
    }

    private func openSettings() {
        environment.routes.openSettings()
    }
}
