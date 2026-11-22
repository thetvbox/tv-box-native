import Foundation

/// Reads a member's notifications, records that they've seen them, and clears them.
public nonisolated protocol NotificationsBackend: Sendable {
    func fetchRecent(userID: UUID, limit: Int) async throws -> [AppNotification]
    func unseenCount(userID: UUID) async throws -> Int
    func markAllSeen(userID: UUID, at date: Date) async throws
    func deleteSeen(userID: UUID, before date: Date) async throws
    func delete(userID: UUID, ids: [UUID]) async throws
    func deleteAll(userID: UUID) async throws
}

/// The badge on the app icon.
public nonisolated protocol AppBadge: Sendable {
    func setCount(_ count: Int) async
}
