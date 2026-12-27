import SwiftUI
import TVBoxData
import TVBoxHome
import TVBoxNotifications

extension View {
    /// Has iOS ask about notifications once there's a show or a person to hear about, rather than at the door.
    func asksForNotifications(_ push: PushModel, home: HomeModel, follows: FollowStore) -> some View {
        modifier(NotificationRequest(push: push, home: home, follows: follows))
    }
}

/// Waits for the first show, the first person followed or asked, or the first request, then a moment more so the prompt follows it.
private struct NotificationRequest: ViewModifier {
    let push: PushModel
    let home: HomeModel
    let follows: FollowStore

    private var hasNews: Bool {
        (home.phase == .loaded && !home.hasNoShows) || !follows.following.isEmpty || !follows.asked.isEmpty || !follows.requests.isEmpty
    }

    func body(content: Content) -> some View {
        content.task(id: hasNews) {
            guard hasNews else { return }
            try? await Task.sleep(for: ShellViewConstants.notificationPause)
            guard !Task.isCancelled else { return }
            await push.hasNewsToSend()
        }
    }
}
