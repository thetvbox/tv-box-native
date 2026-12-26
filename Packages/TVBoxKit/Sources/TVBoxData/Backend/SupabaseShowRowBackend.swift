import Foundation
import Supabase

/// Stores one kind of per-user, per-show row in its Supabase table.
public nonisolated final class SupabaseShowRowBackend<Row: TrackedShowRow>: ShowRowBackend {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func fetch(userID: UUID, limit: Int) async throws -> [Row] {
        try await SupabaseRows.paged(maxRows: limit) { [client] from, to in
            client.from(Row.tableName)
                .select(DataSchema.Select.all, count: SupabaseRows.countOption(from: from))
                .eq(DataSchema.Column.userID, value: userID)
                .order(Row.timestampColumn, ascending: false)
                .order(DataSchema.Column.id)
                .range(from: from, to: to)
        }
    }

    public func fetchOne(userID: UUID, showID: Int) async throws -> Row? {
        try await client.from(Row.tableName)
            .select()
            .eq(DataSchema.Column.userID, value: userID)
            .eq(DataSchema.Column.showID, value: showID)
            .maybeSingle()
            .execute()
            .value
    }

    public func fetchForShows(showIDs: [Int]) async throws -> [WithUser<Row>] {
        try await SupabaseRows.batched(showIDs) { [client] batch in
            try await SupabaseRows.paged(maxRows: DataLimits.activityFetch) { from, to in
                client.from(Row.tableName)
                    .select(DataSchema.Select.withUsername, count: SupabaseRows.countOption(from: from))
                    .in(DataSchema.Column.showID, values: batch)
                    .order(DataSchema.Column.id)
                    .range(from: from, to: to)
            }
        }
    }

    public func fetchAllUsers(limit: Int) async throws -> [WithUser<Row>] {
        try await SupabaseRows.paged(maxRows: limit) { [client] from, to in
            client.from(Row.tableName)
                .select(DataSchema.Select.withUsername, count: SupabaseRows.countOption(from: from))
                .order(Row.timestampColumn, ascending: false)
                .order(DataSchema.Column.id)
                .range(from: from, to: to)
        }
    }

    public func upsert(_ row: Row) async throws -> Row {
        try await SupabaseRows.row(
            client.from(Row.tableName)
                .upsert(SupabaseRows.payload(of: row, nullable: Row.nullableColumns), onConflict: DataSchema.Conflict.userShow)
                .select()
        )
    }

    public func delete(userID: UUID, showID: Int) async throws {
        try await client.from(Row.tableName)
            .delete(returning: .minimal)
            .eq(DataSchema.Column.userID, value: userID)
            .eq(DataSchema.Column.showID, value: showID)
            .execute()
    }
}
