import Foundation
import Supabase

/// Reads `notifications`, which database triggers fill when a followed member follows, rates, or finishes something.
public nonisolated final class SupabaseNotificationsBackend: NotificationsBackend {
    private typealias Schema = NotificationsConstants.Schema
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func fetchRecent(userID: UUID, limit: Int) async throws -> [AppNotification] {
        let rows: [KnownNotification] = try await client.from(Schema.table)
            .select(Schema.all)
            .eq(Schema.userID, value: userID)
            .order(Schema.createdAt, ascending: false)
            .limit(limit)
            .execute()
            .value
        return rows.compactMap(\.notification)
    }

    public func unseenCount(userID: UUID) async throws -> Int {
        let response: PostgrestResponse<Void> = try await client.from(Schema.table)
            .select(Schema.id, count: .exact)
            .eq(Schema.userID, value: userID)
            .filter(Schema.seenAt, operator: Schema.isOperator, value: Schema.null)
            .limit(1)
            .execute()
        return response.count ?? 0
    }

    public func markAllSeen(userID: UUID, at date: Date) async throws {
        try await client.from(Schema.table)
            .update(SeenAt(seenAt: date), returning: .minimal)
            .eq(Schema.userID, value: userID)
            .filter(Schema.seenAt, operator: Schema.isOperator, value: Schema.null)
            .execute()
    }

    public func deleteSeen(userID: UUID, before date: Date) async throws {
        try await client.from(Schema.table)
            .delete(returning: .minimal)
            .eq(Schema.userID, value: userID)
            .filter(Schema.seenAt, operator: Schema.isNotOperator, value: Schema.null)
            .lt(Schema.seenAt, value: date.ISO8601Format())
            .execute()
    }

    public func delete(userID: UUID, ids: [UUID]) async throws {
        try await client.from(Schema.table)
            .delete(returning: .minimal)
            .eq(Schema.userID, value: userID)
            .in(Schema.id, values: ids)
            .execute()
    }

    public func deleteAll(userID: UUID) async throws {
        try await client.from(Schema.table)
            .delete(returning: .minimal)
            .eq(Schema.userID, value: userID)
            .execute()
    }
}

private nonisolated struct SeenAt: Encodable, Sendable {
    let seenAt: Date

    enum CodingKeys: String, CodingKey {
        case seenAt = "seen_at"
    }
}

/// A notification, or nothing when it's of a kind this version doesn't know, so a newer kind never hides the rest.
private nonisolated struct KnownNotification: Decodable {
    let notification: AppNotification?

    private enum CodingKeys: String, CodingKey {
        case kind = "type"
    }

    init(from decoder: any Decoder) throws {
        let kind = try decoder.container(keyedBy: CodingKeys.self).decode(String.self, forKey: .kind)
        notification = AppNotification.Kind(rawValue: kind) == nil ? nil : try AppNotification(from: decoder)
    }
}
