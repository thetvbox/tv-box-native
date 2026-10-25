import Foundation

/// One logged rewatch of a show; duplicates are expected.
public nonisolated struct ShowRewatch: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public let userID: UUID
    public let showID: Int
    public let showName: String
    public let showPosterPath: String?
    public let rewatchedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case showID = "show_id"
        case showName = "show_name"
        case showPosterPath = "show_poster_path"
        case rewatchedAt = "rewatched_at"
    }

    public static func draft(userID: UUID, show: ShowRef, at date: Date) -> ShowRewatch {
        ShowRewatch(id: UUID(), userID: userID, showID: show.id, showName: show.name, showPosterPath: show.posterPath, rewatchedAt: date)
    }
}
