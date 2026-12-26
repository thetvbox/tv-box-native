import Foundation

/// Writes the answers collected during onboarding.
public protocol ProfileBackend: Sendable {
    func saveName(userID: UUID, firstName: String, lastName: String) async throws
    func saveBirthday(userID: UUID, date: Date) async throws
    func saveDisplayName(userID: UUID, displayName: String?) async throws
    func completeProfile(userID: UUID) async throws
}
