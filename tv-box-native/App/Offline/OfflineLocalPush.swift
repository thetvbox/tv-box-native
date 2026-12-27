import Foundation
import TVBoxData
import TVBoxNotifications
import UserNotifications

/// A friend's rating, a follow request, or the weekly digest, delivered by the system and shaped like the server's push, to tap.
nonisolated enum OfflineLocalPush {
    static func scheduleIfAsked() async {
        guard ProcessInfo.processInfo.arguments.contains(UITestArgument.localPush) else { return }
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) == true else { return }
        let show = ShowRef(id: OfflineConstants.Watching.severance, name: "Severance", posterPath: nil)
        let content = UNMutableNotificationContent()
        if ProcessInfo.processInfo.arguments.contains(UITestArgument.localDigest) {
            content.title = "Your Friends This Week"
            content.body = "@grace watched 3 episodes, including Severance"
            content.userInfo = NotificationPayload.weeklyDigestUserInfo
        } else if ProcessInfo.processInfo.arguments.contains(UITestArgument.requests) {
            content.title = "Follow request"
            content.body = "@katherine wants to follow you"
            content.categoryIdentifier = PushCategory.followRequest
            content.userInfo = NotificationPayload.followRequestUserInfo(actor: "katherine")
        } else {
            content.title = "@grace rated a show"
            content.body = "Severance"
            content.categoryIdentifier = PushCategory.show
            content.userInfo = NotificationPayload.userInfo(show: show, actor: "grace")
        }
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: OfflineConstants.localPushDelay, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger))
    }
}
