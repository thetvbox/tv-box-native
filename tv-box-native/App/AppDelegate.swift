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
            // Skips UIKit's transition animations in UI tests, unless one asks for them.
            UIView.setAnimationsEnabled(OfflineConstants.keepsTransitions)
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
        await pushArrived(NotificationPayload(userInfo: notification.request.content.userInfo))
        return [.banner, .list, .sound, .badge]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let payload = NotificationPayload(userInfo: response.notification.request.content.userInfo)
        switch response.actionIdentifier {
        case PushCategory.Action.followBack: await followBack(payload.actor)
        case PushCategory.Action.accept: await answerRequest(from: payload.actor, accept: true)
        case PushCategory.Action.decline: await answerRequest(from: payload.actor, accept: false)
        case PushCategory.Action.addToWatchlist: await addToWatchlist(payload.show)
        default: openNotification(NotificationLink(payload: payload))
        }
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, openSettingsFor notification: UNNotification?) {
        Task { await openNotificationSettings() }
    }

    /// Counts it on the bell, and when it's about who follows whom, reads that again so requests and buttons are right at once.
    private func pushArrived(_ payload: NotificationPayload) async {
        guard case .ready(let user) = environment.authModel.phase else { return }
        async let counted: Void = environment.notifications.refreshCount(userID: user.id)
        if payload.isAboutFollowing { await environment.data.members.directory(for: user.id).refreshFollows() }
        await counted
    }

    /// Opens the notifications, on the show or person the push is about when the app can tell which.
    private func openNotification(_ link: NotificationLink?) {
        switch link {
        case .show(let show):
            environment.routes.openNotifications(at: .show(show))
        case .member(let username):
            environment.routes.openNotifications(at: .username(username))
        case .requests:
            environment.routes.openNotifications(at: .followRequests)
        case .activity:
            environment.routes.openActivity()
        case .newEpisodes(let show):
            if let show { environment.routes.openOnHome(show) } else { environment.routes.openHome() }
        case nil:
            environment.routes.openNotifications()
        }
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
        guard directory.state(of: member) == .none else { return }
        await directory.follow(member)
        guard let message = directory.saveError else { return }
        directory.dismissSaveError()
        await PushActionFailure.followBack.post(message)
    }

    /// Lets in or turns down whoever asked, straight from the push; a request already answered elsewhere needs nothing more.
    private func answerRequest(from username: String?, accept: Bool) async {
        guard let user = await environment.authModel.signedInUser(), let username else { return }
        let directory = environment.data.members.directory(for: user.id)
        await directory.load()
        await directory.refreshFollows()
        guard directory.phase == .loaded else { return await PushActionFailure.answerRequest.post(directory.loadError) }
        guard let asker = directory.requests.first(where: { $0.username == username }) else { return }
        guard !(await directory.answerRequest(from: asker, accept: accept)) else {
            return await environment.notifications.refreshCount(userID: user.id)
        }
        let reason = directory.saveError
        directory.dismissSaveError()
        await PushActionFailure.answerRequest.post(reason)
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

    private func openNotificationSettings() {
        environment.routes.openNotificationSettings()
    }
}
