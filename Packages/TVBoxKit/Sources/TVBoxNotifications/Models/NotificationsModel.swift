import Foundation
import Observation
import os

/// The signed-in member's notifications: the unseen count behind the bell and the app icon badge, and the list the bell opens.
@MainActor
@Observable
public final class NotificationsModel {
    public private(set) var unseenCount = 0
    public private(set) var items: [AppNotification] = []
    public private(set) var isLoading = false
    public private(set) var errorMessage: String?
    /// Why clearing or deleting didn't go through; the notifications are back on the list.
    public private(set) var changeError: String?
    /// Why pulling to refresh failed while the list already showed, which keeps what it had.
    public private(set) var refreshError: String?

    @ObservationIgnored private let backend: any NotificationsBackend
    @ObservationIgnored private let badge: any AppBadge
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private let logger = Logger(subsystem: NotificationsLog.subsystem, category: NotificationsLog.category)

    public init(backend: any NotificationsBackend, badge: any AppBadge, now: @escaping @Sendable () -> Date = { .now }) {
        self.backend = backend
        self.badge = badge
        self.now = now
    }

    /// The list split into days, newest first.
    public var days: [NotificationDay] {
        NotificationDay.group(items, calendar: .current, now: now())
    }

    /// Re-reads the unseen count; an answer that arrives after the list was opened is dropped.
    public func refreshCount(userID: UUID) async {
        let asked = generation
        do {
            let count = try await backend.unseenCount(userID: userID)
            guard asked == generation else { return }
            await show(count: count)
        } catch {
            logger.error("Unseen notification count failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Loads the list, then marks everything seen and clears notifications seen long ago; a list already shown stays if a reload fails.
    public func open(userID: UUID) async {
        generation += 1
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            items = try await backend.fetchRecent(userID: userID, limit: NotificationsConstants.fetchLimit)
        } catch {
            logger.error("Loading notifications failed: \(error.localizedDescription, privacy: .public)")
            let message = String(localized: "Couldn't load your notifications. Try again.", bundle: .module)
            if items.isEmpty { errorMessage = message } else { refreshError = message }
            return
        }
        await markSeen(userID: userID)
    }

    /// Clears the badge once the list is up; if the server didn't hear, the dots come back next time instead of hiding the list.
    private func markSeen(userID: UUID) async {
        do {
            let openedAt = now()
            try await backend.markAllSeen(userID: userID, at: openedAt)
            let staleBefore = openedAt.addingTimeInterval(-NotificationsConstants.staleSeenInterval)
            try await backend.deleteSeen(userID: userID, before: staleBefore)
            await show(count: 0)
        } catch {
            logger.error("Marking notifications seen failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Deletes one notification, putting it back if the server didn't hear.
    public func delete(_ notification: AppNotification, userID: UUID) async {
        let before = items
        items.removeAll { $0.id == notification.id }
        do {
            try await backend.delete(userID: userID, ids: [notification.id])
        } catch {
            undoChange(to: before, error)
        }
    }

    /// Deletes every notification, putting them back if the server didn't hear.
    public func clearAll(userID: UUID) async {
        let before = items
        items = []
        do {
            try await backend.deleteAll(userID: userID)
            await show(count: 0)
        } catch {
            undoChange(to: before, error)
        }
    }

    public func dismissChangeError() {
        changeError = nil
    }

    public func dismissRefreshError() {
        refreshError = nil
    }

    private func undoChange(to items: [AppNotification], _ error: any Error) {
        logger.error("Clearing notifications failed: \(error.localizedDescription, privacy: .public)")
        self.items = items
        changeError = String(localized: "Couldn't clear that. Check your connection and try again.", bundle: .module)
    }

    /// Forgets everything when the member signs out.
    public func reset() async {
        generation += 1
        items = []
        errorMessage = nil
        await show(count: 0)
    }

    private func show(count: Int) async {
        unseenCount = count
        await badge.setCount(count)
    }
}

/// Logger names of the notifications module.
nonisolated enum NotificationsLog {
    static let subsystem = "com.thetvbox.ios.notifications"
    static let category = "notifications"
    static let pushCategory = "push"
}
