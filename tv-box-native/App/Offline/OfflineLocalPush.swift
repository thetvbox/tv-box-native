import Foundation
import TVBoxData
import TVBoxNotifications
import UserNotifications

/// A friend's rating, or the weekly digest, delivered by the system itself and shaped like the server's push, for UI tests to tap.
nonisolated enum OfflineLocalPush {
    static func scheduleIfAsked() async {
        guard ProcessInfo.processInfo.arguments.contains(OfflineConstants.localPushArgument) else { return }
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) == true else { return }
        let show = ShowRef(id: OfflineConstants.Watching.severance, name: "Severance", posterPath: nil)
        let content = UNMutableNotificationContent()
        if ProcessInfo.processInfo.arguments.contains(OfflineConstants.localDigestArgument) {
            content.title = "Your Friends This Week"
            content.body = "@grace watched 3 episodes, including Severance"
            content.userInfo = NotificationPayload.weeklyDigestUserInfo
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
