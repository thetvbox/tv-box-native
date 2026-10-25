import Foundation
import Supabase
import TVBoxCore

/// Maps the Supabase session to an `AccountResolution`.
public final class SupabaseSessionBackend: SessionBackend {
    private let client: SupabaseClient

    private static let sessionGoneCodes: [ErrorCode] = [
        .sessionNotFound, .sessionExpired, .refreshTokenNotFound, .refreshTokenAlreadyUsed, .userNotFound
    ]

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func resolveAccount() async throws -> AccountResolution {
        do {
            _ = try await client.auth.session
        } catch let error as AuthError where Self.sessionGoneCodes.contains(error.errorCode) {
            return .signedOut
        }

        var userID: UUID? = try await client.rpc(SupabaseSchema.RPC.currentAppUserID).execute().value
        if userID == nil {
            userID = try await client.rpc(SupabaseSchema.RPC.claimAccountByEmail).execute().value
        }
        guard let userID else { return .needsAccount }

        let user: AppUser = try await client
            .from(SupabaseSchema.Table.users)
            .select(SupabaseSchema.Column.userSelectList)
            .eq(SupabaseSchema.Column.id, value: userID)
            .single()
            .execute()
            .value
        return .account(user)
    }

    public func signOut() async throws {
        try await client.auth.signOut()
    }
}
