import Foundation
import Supabase

/// Keeps the member's choice as a row in `weekly_digest_opt_outs`: a row means off.
public nonisolated final class SupabaseWeeklyDigestBackend: WeeklyDigestBackend {
    private typealias Schema = NotificationsConstants.Schema
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func isOn(userID: UUID) async throws -> Bool {
        let response = try await client.from(Schema.digestOptOuts)
            .select(Schema.userID, head: true, count: .exact)
            .eq(Schema.userID, value: userID)
            .execute()
        return (response.count ?? 0) == 0
    }

    public func set(on: Bool, userID: UUID) async throws {
        if on {
            try await client.from(Schema.digestOptOuts).delete(returning: .minimal).eq(Schema.userID, value: userID).execute()
        } else {
            try await client.from(Schema.digestOptOuts)
                .upsert([Schema.userID: userID], onConflict: Schema.userID, returning: .minimal, ignoreDuplicates: true)
                .execute()
        }
    }
}
