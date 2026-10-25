import Foundation

/// A season of a show, identified by its number and optional name.
public nonisolated struct SeasonRef: Equatable, Hashable, Sendable {
    public let number: Int
    public let name: String?

    public init(number: Int, name: String?) {
        self.number = number
        self.name = name
    }
}

/// A user's star rating for one season of a show.
public nonisolated struct SeasonRating: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public let userID: UUID
    public let showID: Int
    public let showName: String
    public let showPosterPath: String?
    public let seasonNumber: Int
    public let seasonName: String?
    public let rating: Double
    public let ratedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case showID = "show_id"
        case showName = "show_name"
        case showPosterPath = "show_poster_path"
        case seasonNumber = "season_number"
        case seasonName = "season_name"
        case rating
        case ratedAt = "rated_at"
    }

    public static func draft(userID: UUID, show: ShowRef, season: SeasonRef, rating: Double, at date: Date) -> SeasonRating {
        SeasonRating(
            id: UUID(),
            userID: userID,
            showID: show.id,
            showName: show.name,
            showPosterPath: show.posterPath,
            seasonNumber: season.number,
            seasonName: season.name,
            rating: rating,
            ratedAt: date
        )
    }
}
