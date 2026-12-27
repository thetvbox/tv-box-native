import Foundation
import Supabase

/// Runs PostgREST queries and decodes their rows with the client's date handling.
nonisolated enum SupabaseRows {
    static func decode<Value: Decodable>(_ type: Value.Type, from data: Data) throws -> Value {
        do {
            return try PostgrestClient.Configuration.jsonDecoder.decode(type, from: data)
        } catch {
            throw DataError.unreadableResponse
        }
    }

    /// Runs a query that returns many rows.
    @concurrent
    static func rows<Row: Decodable>(_ query: PostgrestTransformBuilder) async throws -> [Row] {
        let response: PostgrestResponse<Void> = try await query.execute()
        return try decode([Row].self, from: response.data)
    }

    /// Runs a query that returns exactly one row.
    @concurrent
    static func row<Row: Decodable>(_ query: PostgrestTransformBuilder) async throws -> Row {
        let response: PostgrestResponse<Void> = try await query.single().execute()
        return try decode(Row.self, from: response.data)
    }

    /// Runs a query that may find nothing, asking for a list of one, since the server logs a missing single row as an error.
    static func firstRow<Row: Decodable & Sendable>(_ query: PostgrestTransformBuilder) async throws -> Row? {
        let found: [Row] = try await rows(query.limit(1))
        return found.first
    }

    /// Reads every row up to a cap by paging the query, counting rows on the first page.
    @concurrent
    static func paged<Row: Decodable & Sendable>(
        maxRows: Int,
        query: @escaping @Sendable (_ from: Int, _ to: Int) -> PostgrestTransformBuilder
    ) async throws -> [Row] {
        try await Pagination.fetchAll(maxRows: maxRows) { from, to in
            let response: PostgrestResponse<Void> = try await query(from, to).execute()
            return Page(rows: try decode([Row].self, from: response.data), totalCount: response.count)
        }
    }

    /// Reads rows for many shows or members in a few requests side by side, each naming few enough to keep its address short.
    @concurrent
    static func batched<Key: Sendable, Row: Sendable>(
        _ keys: [Key], by size: Int = DataLimits.showsPerRequest, fetch: @escaping @Sendable (_ keys: [Key]) async throws -> [Row]
    ) async throws -> [Row] {
        try await withThrowingTaskGroup(of: [Row].self) { group in
            for batch in keys.chunked(by: size) {
                group.addTask { try await fetch(batch) }
            }
            return try await group.reduce(into: []) { $0 += $1 }
        }
    }

    /// Asks for the total only with the first page, which is all `Pagination` reads it from, sparing the server a count per page.
    static func countOption(from offset: Int) -> CountOption? {
        offset == 0 ? .exact : nil
    }

    /// The columns of a row that the client writes, without the server-managed ones; `nullable` columns are sent as null when empty.
    static func payload(of row: some Encodable, nullable: [String] = []) throws -> [String: AnyJSON] {
        let data = try PostgrestClient.Configuration.jsonEncoder.encode(row)
        var columns = try JSONDecoder().decode([String: AnyJSON].self, from: data)
        for column in DataSchema.serverManagedColumns { columns[column] = nil }
        for column in nullable where columns[column] == nil { columns[column] = .null }
        return columns
    }
}
