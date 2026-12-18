import SwiftUI
import TVBoxDesignSystem
import TVBoxNotifications

/// The toolbar bell: a badge with the unseen count, opening the list.
struct NotificationsBellButton: View {
    let notifications: NotificationsModel
    let routes: AppRoutes

    var body: some View {
        BadgedToolbarButton("Notifications", systemImage: NotificationsViewConstants.bell, count: notifications.unseenCount) {
            routes.showingNotifications = true
        }
        .accessibilityLabel(label)
        .accessibilityIdentifier(AccessibilityID.Notifications.bell)
    }

    private var label: Text {
        notifications.unseenCount > 0 ? Text("Notifications, \(notifications.unseenCount) new") : Text("Notifications")
    }
}

#Preview {
    NavigationStack {
        Text("Home")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NotificationsBellButton(
                        notifications: NotificationsModel(backend: OfflineNotificationsBackend(userID: UUID()), badge: SilentAppBadge()),
                        routes: AppRoutes()
                    )
                }
            }
    }
}
