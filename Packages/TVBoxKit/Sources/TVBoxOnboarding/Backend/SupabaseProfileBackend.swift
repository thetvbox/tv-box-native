import Foundation
import Supabase
import TVBoxCore

/// Saves profile answers to `public.users` and the owner-only private profile table.
public final class SupabaseProfileBackend: ProfileBackend {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func saveNames(userID: UUID, names: ProfileNames, username: String?) async throws {
        let given = [
            SupabaseSchema.Column.firstName: names.first,
            SupabaseSchema.Column.lastName: names.last,
            SupabaseSchema.Column.fullName: names.full,
            SupabaseSchema.Column.preferredName: names.display
        ]
        var values = given.mapValues { $0.map(AnyJSON.string) ?? .null }
        if let username { values[SupabaseSchema.Column.username] = .string(username) }
        try await updateUser(userID, values)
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
