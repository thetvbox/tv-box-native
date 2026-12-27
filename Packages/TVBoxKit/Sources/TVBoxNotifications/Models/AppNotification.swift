import Foundation

/// News about people for the signed-in person: a new follower or someone asking to be, a friend's rating, or a finished show.
public nonisolated struct AppNotification: Codable, Identifiable, Equatable, Sendable {
    public nonisolated enum Kind: String, Codable, Sendable {
        case follow
        case showRated = "show_rated"
        case showFinished = "show_finished"
        /// Someone is asking to follow the member.
        case followRequest = "follow_request"
        /// Someone the member asked let them in.
        case followAccepted = "follow_accepted"
    }

    public let id: UUID
    let userID: UUID
    public let actorID: UUID
    public let actorUsername: String
    public let kind: Kind
    public let showID: Int?
    public let showName: String?
    public let showPosterPath: String?
    public let rating: Double?
    public let episodeCount: Int?
    public let createdAt: Date
    public let seenAt: Date?

    public init(
        id: UUID,
        userID: UUID,
        actorID: UUID,
        actorUsername: String,
        kind: Kind,
        showID: Int? = nil,
        showName: String? = nil,
        showPosterPath: String? = nil,
        rating: Double? = nil,
        episodeCount: Int? = nil,
        createdAt: Date,
        seenAt: Date? = nil
    ) {
        self.id = id
        self.userID = userID
        self.actorID = actorID
        self.actorUsername = actorUsername
        self.kind = kind
        self.showID = showID
        self.showName = showName
        self.showPosterPath = showPosterPath
        self.rating = rating
        self.episodeCount = episodeCount
        self.createdAt = createdAt
        self.seenAt = seenAt
    }

    enum CodingKeys: String, CodingKey {
        case id, rating
        case userID = "user_id"
        case actorID = "actor_id"
        case actorUsername = "actor_username"
        case kind = "type"
        case showID = "show_id"
        case showName = "show_name"
        case showPosterPath = "show_poster_path"
        case episodeCount = "episode_count"
        case createdAt = "created_at"
        case seenAt = "seen_at"
    }
}
