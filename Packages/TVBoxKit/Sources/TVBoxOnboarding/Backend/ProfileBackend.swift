import Foundation

/// Writes what a member tells us about themselves.
public protocol ProfileBackend: Sendable {
    func saveNames(userID: UUID, names: ProfileNames) async throws
    func saveBirthday(userID: UUID, date: Date) async throws
    func completeProfile(userID: UUID) async throws
}
