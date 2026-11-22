import Foundation
import TVBoxCore
import os

/// Three unseen notifications held in memory, so UI tests and previews run offline.
public nonisolated final class OfflineNotificationsBackend: NotificationsBackend {
    private let store: OSAllocatedUnfairLock<[AppNotification]>
    private let faults: OfflineFaults

    public init(userID: UUID, now: Date = .now, faults: OfflineFaults = OfflineFaults()) {
        self.faults = faults
        let actorID = UUID()
        store = OSAllocatedUnfairLock(initialState: [
            AppNotification(
                id: UUID(),
                userID: userID,
                actorID: actorID,
                actorUsername: NotificationsConstants.Offline.actor,
                kind: .follow,
                createdAt: now
            ),
            AppNotification(
                id: UUID(),
                userID: userID,
                actorID: actorID,
                actorUsername: NotificationsConstants.Offline.actor,
                kind: .showRated,
                showID: NotificationsConstants.Offline.showID,
                showName: NotificationsConstants.Offline.showName,
                rating: NotificationsConstants.Offline.rating,
                createdAt: now
            ),
            AppNotification(
                id: UUID(),
                userID: userID,
                actorID: actorID,
                actorUsername: NotificationsConstants.Offline.actor,
                kind: .showFinished,
                showID: NotificationsConstants.Offline.finishedShowID,
                showName: NotificationsConstants.Offline.finishedShowName,
                episodeCount: NotificationsConstants.Offline.finishedEpisodes,
                createdAt: now
            )
        ])
    }

    public func fetchRecent(userID: UUID, limit: Int) async throws -> [AppNotification] {
        try await faults.failIfAsked(NotificationsConstants.offlineFaultKind)
        return store.withLock { Array($0.prefix(limit)) }
    }

    public func unseenCount(userID: UUID) async throws -> Int {
        try await faults.failIfAsked()
        return store.withLock { $0.filter { $0.seenAt == nil }.count }
    }

    public func markAllSeen(userID: UUID, at date: Date) async throws {
        try await faults.failIfAsked()
        return store.withLock { items in
            items = items.map { $0.seenAt == nil ? $0.seen(at: date) : $0 }
        }
    }

    public func deleteSeen(userID: UUID, before date: Date) async throws {
        try await faults.failIfAsked()
        return store.withLock { items in
            items.removeAll { $0.seenAt.map { $0 < date } ?? false }
        }
    }

    public func delete(userID: UUID, ids: [UUID]) async throws {
        try await faults.failIfAsked()
        let removed = Set(ids)
        store.withLock { $0.removeAll { removed.contains($0.id) } }
    }

    public func deleteAll(userID: UUID) async throws {
        try await faults.failIfAsked()
        store.withLock { $0.removeAll() }
    }
}

/// A badge that goes nowhere, for UI tests and previews.
public nonisolated struct SilentAppBadge: AppBadge {
    public init() {}

    public func setCount(_ count: Int) async {}
}

extension AppNotification {
    /// The same notification marked seen at the given time.
    nonisolated func seen(at date: Date) -> AppNotification {
        AppNotification(
            id: id,
            userID: userID,
            actorID: actorID,
            actorUsername: actorUsername,
            kind: kind,
            showID: showID,
            showName: showName,
            showPosterPath: showPosterPath,
            rating: rating,
            episodeCount: episodeCount,
            createdAt: createdAt,
            seenAt: date
        )
    }
}
