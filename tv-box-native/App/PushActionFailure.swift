import Foundation
import UserNotifications

/// A button on a push that didn't work, said in a notification of its own since the app isn't open to say it.
enum PushActionFailure: String {
    case followBack = "follow-back-failed"
    case addToWatchlist = "add-to-watchlist-failed"
    case answerRequest = "answer-request-failed"

    private var title: String {
        switch self {
        case .followBack: String(localized: "Couldn't Follow Back")
        case .addToWatchlist: String(localized: "Couldn't Add to Watchlist")
        case .answerRequest: String(localized: "Couldn't Answer the Request")
        }
    }

    func post(_ reason: String?) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = reason ?? String(localized: "Open TV Box to try again.")
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: rawValue, content: content, trigger: nil))
    }
}
