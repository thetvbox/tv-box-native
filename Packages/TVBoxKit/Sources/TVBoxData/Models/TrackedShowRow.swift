import Foundation

/// A per-user row keyed by show, stored in its own table with one timestamp column.
public nonisolated protocol TrackedShowRow: Codable, Identifiable, Equatable, Sendable where ID == UUID {
    static var tableName: String { get }
    static var timestampColumn: String { get }
    static var nullableColumns: [String] { get }
    var userID: UUID { get }
    var showID: Int { get }
}

public nonisolated extension TrackedShowRow {
    static var nullableColumns: [String] { DataSchema.showRowNullableColumns }
}
