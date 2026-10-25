import Foundation

/// A show a user wants to watch later.
public nonisolated struct WatchlistItem: TrackedShowRow {
    public static let tableName = DataSchema.Table.watchlist
    public static let timestampColumn = DataSchema.Column.addedAt

    public let id: UUID
    public let userID: UUID
    public let showID: Int
    public let showName: String
    public let showPosterPath: String?
    public let addedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case showID = "show_id"
        case showName = "show_name"
        case showPosterPath = "show_poster_path"
        case addedAt = "added_at"
    }

    public static func draft(userID: UUID, show: ShowRef, at date: Date) -> WatchlistItem {
        WatchlistItem(id: UUID(), userID: userID, showID: show.id, showName: show.name, showPosterPath: show.posterPath, addedAt: date)
    }
}
