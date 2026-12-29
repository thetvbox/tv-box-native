import Foundation

/// Writes what a member tells us about themselves.
public protocol ProfileBackend: Sendable {
    /// Saves the names, and the username where one is given, all together or not at all.
    func saveNames(userID: UUID, names: ProfileNames, username: String?) async throws
    func saveBirthday(userID: UUID, date: Date) async throws
    func completeProfile(userID: UUID) async throws
}
