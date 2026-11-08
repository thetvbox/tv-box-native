import Foundation

/// Reads a member's notifications and records that they've seen them.
public nonisolated protocol NotificationsBackend: Sendable {
    func fetchRecent(userID: UUID, limit: Int) async throws -> [AppNotification]
    func unseenCount(userID: UUID) async throws -> Int
    func markAllSeen(userID: UUID, at date: Date) async throws
    func deleteSeen(userID: UUID, before date: Date) async throws
}

/// The badge on the app icon.
public nonisolated protocol AppBadge: Sendable {
    func setCount(_ count: Int) async
}
