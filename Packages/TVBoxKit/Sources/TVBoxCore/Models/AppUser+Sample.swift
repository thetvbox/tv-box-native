import Foundation

public nonisolated extension AppUser {
    /// A fully populated user for previews and tests.
    static func sample(
        firstName: String? = "Tarun",
        lastName: String? = "Ravipati",
        profileCompletedAt: Date? = .now
    ) -> AppUser {
        AppUser(
            id: UUID(),
            email: "tarun@example.com",
            username: "tarun",
            firstName: firstName,
            lastName: lastName,
            displayName: nil,
            avatarPath: nil,
            createdAt: .now,
            profileCompletedAt: profileCompletedAt
        )
    }
}
