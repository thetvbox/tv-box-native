import Foundation
import TVBoxCore

/// A member of the group as everyone else sees them: no email, just their names and picture.
public nonisolated struct Member: Codable, Identifiable, Equatable, Hashable, Sendable {
    public let id: UUID
    public let username: String
    public let firstName: String?
    public let lastName: String?
    public let displayName: String?
    public let avatarPath: String?
    /// Whether anyone can follow them without asking; nil in answers that don't say.
    private let open: Bool?

    enum CodingKeys: String, CodingKey {
        case id, username
        case firstName = "first_name"
        case lastName = "last_name"
        case displayName = "preferred_name"
        case avatarPath = "avatar_path"
        case open = "is_open"
    }

    /// Following someone open to anyone is instant; everyone else is asked.
    public var isOpen: Bool { open == true }

    public var nameForDisplay: String {
        DisplayName.choose(display: displayName, first: firstName, username: username)
    }
}
