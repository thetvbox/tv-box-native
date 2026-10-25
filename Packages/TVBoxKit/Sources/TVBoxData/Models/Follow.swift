import Foundation

/// One user following another.
public nonisolated struct Follow: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public let followerID: UUID
    public let followedID: UUID
    public let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case followerID = "follower_id"
        case followedID = "followed_id"
        case createdAt = "created_at"
    }
}
