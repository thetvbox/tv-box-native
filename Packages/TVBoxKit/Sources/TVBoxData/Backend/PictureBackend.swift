import Foundation

/// Keeps each member's profile picture, one at a time.
public nonisolated protocol PictureBackend: Sendable {
    /// Uploads a JPEG as the member's picture, in place of any earlier one, and returns where it's kept.
    func save(_ picture: Data, userID: UUID) async throws -> String
    /// Takes the member's picture away, back to their initials.
    func remove(userID: UUID) async throws
}
