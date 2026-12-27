import Foundation
import Supabase

/// Reads and saves a member's own privacy choices.
public nonisolated protocol PrivacyBackend: Sendable {
    func fetch(userID: UUID) async throws -> MemberPrivacy
    func save(_ privacy: MemberPrivacy, userID: UUID) async throws
}

/// Privacy choices on the member's row in `users`.
public nonisolated final class SupabasePrivacyBackend: PrivacyBackend {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func fetch(userID: UUID) async throws -> MemberPrivacy {
        try await SupabaseRows.row(
            client.from(DataSchema.Table.users).select(DataSchema.Select.privacy).eq(DataSchema.Column.id, value: userID)
        )
    }

    /// Reads the row back, so a save that changed nothing counts as failed.
    public func save(_ privacy: MemberPrivacy, userID: UUID) async throws {
        let _: MemberPrivacy = try await SupabaseRows.row(
            client.from(DataSchema.Table.users).update(privacy).eq(DataSchema.Column.id, value: userID).select(DataSchema.Select.privacy)
        )
    }
}
