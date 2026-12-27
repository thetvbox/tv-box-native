import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxNotifications

/// The newest notifications by day; opening the list marks them seen, and each opens the show or person it's about.
struct NotificationsListView: View {
    let notifications: NotificationsModel
    let user: AppUser
    let data: DataServices
    let routes: AppRoutes
    @State private var stack: PeopleStack
    @State private var confirmingClear = false
    @Environment(\.dismiss) private var dismiss

    init(notifications: NotificationsModel, user: AppUser, data: DataServices, routes: AppRoutes) {
        self.notifications = notifications
        self.user = user
        self.data = data
        self.routes = routes
        _stack = State(initialValue: PeopleStack(routes: routes, path: \.notificationsPath))
    }

    var body: some View {
        @Bindable var routes = routes
        NavigationStack(path: $routes.notificationsPath) {
            content
                .navigationTitle("Notifications")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    if !notifications.items.isEmpty { clearAllMenu }
                    ToolbarItem(placement: .topBarTrailing) {
                        CloseButton { dismiss() }
                    }
                }
                .confirmationDialog("Clear All Notifications?", isPresented: $confirmingClear, titleVisibility: .visible) {
                    Button("Clear All", role: .destructive) {
                        Task { await notifications.clearAll(userID: userID) }
                    }
                    .accessibilityIdentifier(AccessibilityID.Notifications.confirmClear)
                } message: {
                    Text("They're removed on every device, the website included.")
                }
                .errorAlert("Couldn't Clear", message: notifications.changeError, dismiss: notifications.dismissChangeError)
                .background {
                    Color.clear
                        .errorAlert("Couldn't Refresh", message: notifications.refreshError, dismiss: notifications.dismissRefreshError)
                }
                .peopleDestinations(user: user, data: data)
        }
        .environment(\.peopleStack, stack)
        .followSaveErrorAlert(data.members.directory(for: user.id))
        .undoToast(data.members.library(for: user.id).undo)
        .task { await notifications.open(userID: user.id) }
    }

    private var userID: UUID {
        user.id
    }

    @ViewBuilder
    private var content: some View {
        if let message = notifications.errorMessage {
            LoadFailureView(title: "Couldn't Load Notifications", message: message, retryID: AccessibilityID.Notifications.retry) {
                await notifications.open(userID: userID)
            }
        } else if notifications.items.isEmpty {
            if !notifications.hasLoaded {
                LoadingIndicator()
            } else {
                EmptyState(
                    "No Notifications Yet",
                    systemImage: NotificationsViewConstants.bell,
                    description: Text("New followers, and ratings and finished shows from people you follow, show up here.")
                )
            }
        } else {
            List {
                ForEach(notifications.days) { day in
                    Section {
                        ForEach(day.items) { notification in
                            NavigationLink(value: NotificationLink.route(for: notification)) {
                                NotificationRow(notification: notification)
                            }
                            .accessibilityIdentifier(AccessibilityID.Notifications.row(notification.id))
                            .swipeActions {
                                Button("Delete", systemImage: NotificationsViewConstants.delete, role: .destructive) {
                                    Task { await notifications.delete(notification, userID: userID) }
                                }
                            }
                        }
                    } header: {
                        SectionTitle(DayHeading(day: day.start).text)
                    }
                }
            }
            .pullToRefresh { await notifications.open(userID: userID) }
            .accessibilityIdentifier(AccessibilityID.Notifications.list)
        }
    }

    /// Clearing everything is rare and can't be undone, so it waits in the system's overflow menu behind a confirmation.
    private var clearAllMenu: some ToolbarContent {
        AdaptiveOverflowMenu {
            Button("Clear All", systemImage: NotificationsViewConstants.delete, role: .destructive) { confirmingClear = true }
        }
    }
}

#Preview {
    let environment = PreviewSamples.environment()
    NotificationsListView(
        notifications: environment.notifications,
        user: PreviewSamples.user,
        data: environment.data,
        routes: environment.routes
    )
}
