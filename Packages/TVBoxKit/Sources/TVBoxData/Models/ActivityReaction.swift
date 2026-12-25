import Foundation

/// The six reactions a member can leave on something a friend did, like Tapbacks in Messages.
public nonisolated enum ReactionEmoji: String, CaseIterable, Codable, Sendable {
    case heart = "❤️"
    case laugh = "😂"
    case wow = "😮"
    case sad = "😢"
    case fire = "🔥"
    case clap = "👏"
}

/// Whose activity a reaction is on and which thing they did, such as finishing a show or rating one of its seasons.
public nonisolated struct ReactionTarget: Hashable, Sendable {
    public let userID: UUID
    public let key: String

    public init(userID: UUID, key: String) {
        self.userID = userID
        self.key = key
    }
}

/// One member's reaction to something another member did.
public nonisolated struct ActivityReaction: Codable, Equatable, Sendable {
    public let eventUserID: UUID
    public let eventKey: String
    public let userID: UUID
    public let emoji: ReactionEmoji

    public init(target: ReactionTarget, userID: UUID, emoji: ReactionEmoji) {
        eventUserID = target.userID
        eventKey = target.key
        self.userID = userID
        self.emoji = emoji
    }

    public var target: ReactionTarget {
        ReactionTarget(userID: eventUserID, key: eventKey)
    }

    enum CodingKeys: String, CodingKey {
        case eventUserID = "event_user_id"
        case eventKey = "event_key"
        case userID = "user_id"
        case emoji
    }
}

public nonisolated extension ActivityFeedItem {
    /// What a reaction to this entry is stored against; it stays the same however the entry's stars or date change.
    var reactionTarget: ReactionTarget {
        switch self {
        case .show(let event):
            let show = "show-\(event.showID)"
            return ReactionTarget(userID: event.userID, key: event.seasonNumber.map { "\(show)-season-\($0)" } ?? show)
        case .follow(let event):
            return ReactionTarget(userID: event.followerID, key: "follow-\(event.followedID.uuidString.lowercased())")
        }
    }
}
