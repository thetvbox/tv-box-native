import Foundation

public nonisolated extension AppUser {
    /// A fully populated user for previews, tests, and the offline UI-test app, always with the same id.
    static func sample(
        firstName: String? = SampleNames.person("Jordan"),
        lastName: String? = "Lee",
        profileCompletedAt: Date? = .now
    ) -> AppUser {
        AppUser(
            id: CoreConstants.sampleUserID,
            username: SampleNames.username("jordan"),
            firstName: firstName,
            lastName: lastName,
            displayName: nil,
            avatarPath: nil,
            createdAt: .now,
            profileCompletedAt: profileCompletedAt
        )
    }
}
