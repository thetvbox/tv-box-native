import Foundation

/// What anyone may see of a member before being let in: who they are and how many people follow them and are followed.
public nonisolated struct MemberCard: Decodable, Equatable, Sendable {
    public let member: Member
    /// Whether their shows are the viewer's to see.
    public let canSee: Bool
    public let followerCount: Int
    public let followingCount: Int

    enum CodingKeys: String, CodingKey {
        case canSee = "can_see"
        case followerCount = "followers"
        case followingCount = "following"
    }

    public init(member: Member, canSee: Bool, followerCount: Int, followingCount: Int) {
        self.member = member
        self.canSee = canSee
        self.followerCount = followerCount
        self.followingCount = followingCount
    }

    public init(from decoder: any Decoder) throws {
        member = try Member(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        canSee = try container.decode(Bool.self, forKey: .canSee)
        followerCount = try container.decode(Int.self, forKey: .followerCount)
        followingCount = try container.decode(Int.self, forKey: .followingCount)
    }
}
