import Foundation
import Supabase

/// Keeps the member's choice as a row in an opt-out table such as `weekly_digest_opt_outs`: a row means off.
public nonisolated final class SupabasePushChoiceBackend: PushChoiceBackend {
    private typealias Schema = NotificationsConstants.Schema
    private let client: SupabaseClient
    private let table: String

    /// The Sunday digest of friends' week.
    public static func weeklyDigest(client: SupabaseClient) -> SupabasePushChoiceBackend {
        SupabasePushChoiceBackend(client: client, table: Schema.digestOptOuts)
    }

    /// A push when a friend reacts.
    public static func reactions(client: SupabaseClient) -> SupabasePushChoiceBackend {
        SupabasePushChoiceBackend(client: client, table: Schema.reactionOptOuts)
    }

    private init(client: SupabaseClient, table: String) {
        self.client = client
        self.table = table
    }

    public func isOn(userID: UUID) async throws -> Bool {
        let response = try await client.from(table)
            .select(Schema.userID, head: true, count: .exact)
            .eq(Schema.userID, value: userID)
            .execute()
        return (response.count ?? 0) == 0
    }

    public func set(on: Bool, userID: UUID) async throws {
        if on {
            try await client.from(table).delete(returning: .minimal).eq(Schema.userID, value: userID).execute()
        } else {
            try await client.from(table)
                .upsert([Schema.userID: userID], onConflict: Schema.userID, returning: .minimal, ignoreDuplicates: true)
                .execute()
        }
    }
}
