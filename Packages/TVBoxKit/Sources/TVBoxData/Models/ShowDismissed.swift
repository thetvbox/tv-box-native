import Foundation

/// A show a user hid from Now Watching without touching its progress.
public nonisolated struct ShowDismissed: TrackedShowRow {
    public static let tableName = DataSchema.Table.showDismissed
    public static let timestampColumn = DataSchema.Column.dismissedAt
    public static let nullableColumns: [String] = []

    public let id: UUID
    public let userID: UUID
    public let showID: Int
    public let dismissedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case showID = "show_id"
        case dismissedAt = "dismissed_at"
    }

    public static func draft(userID: UUID, showID: Int, at date: Date) -> ShowDismissed {
        ShowDismissed(id: UUID(), userID: userID, showID: showID, dismissedAt: date)
    }
}
