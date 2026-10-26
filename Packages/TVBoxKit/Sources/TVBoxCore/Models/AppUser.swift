import Foundation

/// Mirrors `public.users` plus the native-only profile columns.
public nonisolated struct AppUser: Identifiable, Equatable, Sendable, Codable {
    public let id: UUID
    public var email: String
    public var username: String
    public var firstName: String?
    public var lastName: String?
    public var displayName: String?
    public var avatarPath: String?
    public var createdAt: Date
    public var profileCompletedAt: Date?

    public init(
        id: UUID,
        email: String,
        username: String,
        firstName: String?,
        lastName: String?,
        displayName: String?,
        avatarPath: String?,
        createdAt: Date,
        profileCompletedAt: Date?
    ) {
        self.id = id
        self.email = email
        self.username = username
        self.firstName = firstName
        self.lastName = lastName
        self.displayName = displayName
        self.avatarPath = avatarPath
        self.createdAt = createdAt
        self.profileCompletedAt = profileCompletedAt
    }

    enum CodingKeys: String, CodingKey {
        case id, email, username
        case firstName = "first_name"
        case lastName = "last_name"
        case displayName = "preferred_name"
        case avatarPath = "avatar_path"
        case createdAt = "created_at"
        case profileCompletedAt = "profile_completed_at"
    }

    /// The name shown across the app: display name, then first name, then username.
    public var nameForDisplay: String {
        Self.present(displayName) ?? Self.present(firstName) ?? username
    }

    /// A name with something in it; blank or whitespace-only text counts as missing.
    private static func present(_ name: String?) -> String? {
        name.flatMap { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : $0 }
    }
}
