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
            if items.isEmpty { errorMessage = String(localized: "Couldn't load your notifications. Try again.", bundle: .module) }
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
