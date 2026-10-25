import Foundation
import Supabase
import TVBoxCore

/// Saves onboarding answers to `public.users` and the owner-only private profile table.
public final class SupabaseProfileBackend: ProfileBackend {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func saveName(userID: UUID, firstName: String, lastName: String) async throws {
        try await updateUser(userID, [
            SupabaseSchema.Column.firstName: .string(firstName),
            SupabaseSchema.Column.lastName: .string(lastName),
            SupabaseSchema.Column.fullName: .string("\(firstName) \(lastName)")
        ])
    }

    public func saveBirthday(userID: UUID, date: Date) async throws {
        let row: [String: AnyJSON] = [
            SupabaseSchema.Column.userID: .string(userID.uuidString),
            SupabaseSchema.Column.dateOfBirth: .string(BirthdayRules.isoDay(date))
        ]
        try await client
            .from(SupabaseSchema.Table.userPrivateProfile)
            .upsert(row, onConflict: SupabaseSchema.Column.userID)
            .execute()
    }

    public func saveDisplayName(userID: UUID, displayName: String?) async throws {
        try await updateUser(userID, [SupabaseSchema.Column.preferredName: displayName.map(AnyJSON.string) ?? .null])
    }

    public func completeProfile(userID: UUID) async throws {
        try await updateUser(userID, [SupabaseSchema.Column.profileCompletedAt: .string(Date.now.formatted(.iso8601))])
    }

    /// Treats an update that touched no rows as a failed save.
    private func updateUser(_ userID: UUID, _ values: [String: AnyJSON]) async throws {
        let updated: [UpdatedRow] = try await client
            .from(SupabaseSchema.Table.users)
            .update(values)
            .eq(SupabaseSchema.Column.id, value: userID)
            .select(SupabaseSchema.Column.id)
            .execute()
            .value
        if updated.isEmpty { throw BackendError.server(String(localized: "Couldn't save your profile. Try again.", bundle: .module)) }
    }
}

private nonisolated struct UpdatedRow: Decodable {
    let id: UUID
}
