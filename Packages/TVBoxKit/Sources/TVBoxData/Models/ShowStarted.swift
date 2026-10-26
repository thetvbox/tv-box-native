import Foundation

/// A show a user declared they started, before any episode is marked watched.
public nonisolated struct ShowStarted: TrackedShowRow {
    public static let tableName = DataSchema.Table.showStarted
    public static let timestampColumn = DataSchema.Column.startedAt
    public static let nullableColumns = [DataSchema.Column.showPosterPath, DataSchema.Column.showTotalEpisodes]

    public let id: UUID
    public let userID: UUID
    public let showID: Int
    public let showName: String
    public let showPosterPath: String?
    public let showTotalEpisodes: Int?
    public let startedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case showID = "show_id"
        case showName = "show_name"
        case showPosterPath = "show_poster_path"
        case showTotalEpisodes = "show_total_episodes"
        case startedAt = "started_at"
    }

    public static func draft(userID: UUID, show: ShowRef, totalEpisodes: Int?, at date: Date) -> ShowStarted {
        ShowStarted(
            id: UUID(),
            userID: userID,
            showID: show.id,
            showName: show.name,
            showPosterPath: show.posterPath,
            showTotalEpisodes: totalEpisodes,
            startedAt: date
        )
    }
}
