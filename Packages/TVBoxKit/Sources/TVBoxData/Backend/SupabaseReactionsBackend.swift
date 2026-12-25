import Foundation
import Supabase

/// Stores reactions in `activity_reactions`, where row-level security lets members change only their own.
public nonisolated final class SupabaseReactionsBackend: ReactionsBackend {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func fetchAll(limit: Int) async throws -> [ActivityReaction] {
        try await SupabaseRows.paged(maxRows: limit) { [client] from, to in
            client.from(DataSchema.Table.activityReactions)
                .select(DataSchema.Select.reaction, count: SupabaseRows.countOption(from: from))
                .order(DataSchema.Column.createdAt, ascending: false)
                .order(DataSchema.Column.id)
                .range(from: from, to: to)
        }
    }

    public func react(_ reaction: ActivityReaction) async throws {
        try await client.from(DataSchema.Table.activityReactions)
            .upsert(reaction, onConflict: DataSchema.Conflict.reaction, returning: .minimal)
            .execute()
    }

    public func removeReaction(on target: ReactionTarget, userID: UUID) async throws {
        try await client.from(DataSchema.Table.activityReactions)
            .delete(returning: .minimal)
            .eq(DataSchema.Column.eventUserID, value: target.userID)
            .eq(DataSchema.Column.eventKey, value: target.key)
            .eq(DataSchema.Column.userID, value: userID)
            .execute()
    }
}
