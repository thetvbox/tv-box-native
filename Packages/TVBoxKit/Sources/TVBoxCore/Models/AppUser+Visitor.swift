import Foundation

public nonisolated extension AppUser {
    /// Someone looking around before they have an account: no name, and an id no account can have.
    static let visitor = AppUser(
        id: CoreConstants.visitorID, username: "", firstName: nil, lastName: nil, displayName: nil, avatarPath: nil,
        createdAt: .distantPast, profileCompletedAt: nil
    )
}
