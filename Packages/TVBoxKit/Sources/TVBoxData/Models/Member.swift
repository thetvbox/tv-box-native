import Foundation

/// A member of the group as everyone else sees them: no email, just their names, photo, and when they joined.
public nonisolated struct Member: Codable, Identifiable, Equatable, Hashable, Sendable {
    public let id: UUID
    public let username: String
    public let firstName: String?
    public let lastName: String?
    public let displayName: String?
    public let avatarPath: String?
    public let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, username
        case firstName = "first_name"
        case lastName = "last_name"
        case displayName = "preferred_name"
        case avatarPath = "avatar_path"
        case createdAt = "created_at"
    }

    /// The name shown across the app: display name, then first name, then username.
    public var nameForDisplay: String {
        [displayName, firstName].compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }.first { !$0.isEmpty } ?? username
    }
}
