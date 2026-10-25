import Foundation

/// A show a user deliberately stopped watching.
public nonisolated struct ShowDropped: TrackedShowRow {
    public static let tableName = DataSchema.Table.showDropped
    public static let timestampColumn = DataSchema.Column.droppedAt

    public let id: UUID
    public let userID: UUID
    public let showID: Int
    public let showName: String
    public let showPosterPath: String?
    public let droppedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case showID = "show_id"
        case showName = "show_name"
        case showPosterPath = "show_poster_path"
        case droppedAt = "dropped_at"
    }

    public static func draft(userID: UUID, show: ShowRef, at date: Date) -> ShowDropped {
        ShowDropped(id: UUID(), userID: userID, showID: show.id, showName: show.name, showPosterPath: show.posterPath, droppedAt: date)
    }
}
