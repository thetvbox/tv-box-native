import Foundation

/// A user's star rating for a whole show.
public nonisolated struct ShowRating: TrackedShowRow {
    public static let tableName = DataSchema.Table.showRatings
    public static let timestampColumn = DataSchema.Column.ratedAt

    public let id: UUID
    public let userID: UUID
    public let showID: Int
    public let showName: String
    public let showPosterPath: String?
    public let rating: Double
    public let ratedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case showID = "show_id"
        case showName = "show_name"
        case showPosterPath = "show_poster_path"
        case rating
        case ratedAt = "rated_at"
    }

    public static func draft(userID: UUID, show: ShowRef, rating: Double, at date: Date) -> ShowRating {
        ShowRating(
            id: UUID(),
            userID: userID,
            showID: show.id,
            showName: show.name,
            showPosterPath: show.posterPath,
            rating: rating,
            ratedAt: date
        )
    }
}
