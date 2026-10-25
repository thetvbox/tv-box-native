import Foundation
import Supabase

/// Stores rewatches in `show_rewatches`; duplicates are expected, so writes are plain inserts.
public nonisolated final class SupabaseRewatchBackend: RewatchBackend {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func fetch(userID: UUID, showID: Int) async throws -> [ShowRewatch] {
        try await SupabaseRows.rows(
            client.from(DataSchema.Table.showRewatches)
                .select()
                .eq(DataSchema.Column.userID, value: userID)
                .eq(DataSchema.Column.showID, value: showID)
                .order(DataSchema.Column.rewatchedAt, ascending: false)
        )
    }

    public func fetchRecent(userID: UUID, limit: Int) async throws -> [ShowRewatch] {
        try await SupabaseRows.paged(maxRows: limit) { [client] from, to in
            client.from(DataSchema.Table.showRewatches)
                .select(DataSchema.Select.all, count: .exact)
                .eq(DataSchema.Column.userID, value: userID)
                .order(DataSchema.Column.rewatchedAt, ascending: false)
                .order(DataSchema.Column.id)
                .range(from: from, to: to)
        }
    }

    public func insert(_ rewatch: ShowRewatch) async throws -> ShowRewatch {
        try await SupabaseRows.row(
            client.from(DataSchema.Table.showRewatches).insert(SupabaseRows.payload(of: rewatch)).select()
        )
    }

    public func delete(id: UUID) async throws {
        try await client.from(DataSchema.Table.showRewatches)
            .delete(returning: .minimal)
            .eq(DataSchema.Column.id, value: id)
            .execute()
    }
}
