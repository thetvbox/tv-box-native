import SwiftUI
import TVBoxDesignSystem
import TVBoxNotifications

/// The newest notifications by day; opening the list marks them seen.
struct NotificationsListView: View {
    let notifications: NotificationsModel
    let userID: UUID
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Notifications")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .close) { dismiss() }
                    }
                }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .task { await notifications.open(userID: userID) }
    }

    @ViewBuilder
    private var content: some View {
        if let message = notifications.errorMessage {
            ContentUnavailableView {
                Label("Couldn't load notifications", systemImage: AppSymbols.warning)
            } description: {
                Text(message)
            } actions: {
                GlassActionButton(title: "Try Again", style: .prominent) {
                    Task { await notifications.open(userID: userID) }
                }
                .fixedSize()
            }
        } else if notifications.items.isEmpty {
            if notifications.isLoading {
                ProgressView()
                    .accessibilityLabel("Loading")
            } else {
                ContentUnavailableView(
                    "No notifications yet",
                    systemImage: NotificationsViewConstants.bell,
                    description: Text("New followers, and ratings and finished shows from people you follow, show up here.")
                )
            }
        } else {
            List {
                ForEach(notifications.days) { day in
                    Section {
                        ForEach(day.items) { notification in
                            NotificationRow(notification: notification)
                        }
                    } header: {
                        title(for: day)
                    }
                }
            }
            .refreshable { await notifications.open(userID: userID) }
            .accessibilityIdentifier(AccessibilityID.Notifications.list)
        }
    }

    private func title(for day: NotificationDay) -> Text {
        switch day.label {
        case .today: Text("Today")
        case .yesterday: Text("Yesterday")
        case .date(let date): Text(date, format: .dateTime.weekday(.wide).month(.wide).day())
        }
    }
}

#Preview {
    NotificationsListView(
        notifications: NotificationsModel(backend: OfflineNotificationsBackend(userID: UUID()), badge: SilentAppBadge()),
        userID: UUID()
    )
}
