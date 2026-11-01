import Foundation
import Supabase
import TVBoxCore

/// Creates the `public.users` row for a new session, or links it to an existing account verified on a second session.
public final class SupabaseAccountBackend: AccountBackend {
    private let client: SupabaseClient
    private let linkClient: SupabaseClient
    private let edgeFunctions: EdgeFunctionClient

    public init(client: SupabaseClient, linkClient: SupabaseClient) {
        self.client = client
        self.linkClient = linkClient
        edgeFunctions = EdgeFunctionClient(client: client)
    }

    public func isUsernameAvailable(_ username: String) async throws -> Bool {
        try await client
            .rpc(SupabaseSchema.RPC.usernameAvailable, params: [SupabaseSchema.Column.candidate: username])
            .execute()
            .value
    }

    public func createAccount(username: String, inviteCode: String) async throws {
        guard AuthConstants.isValidUsername(username) else { throw AuthBackendError.invalidUsername }

        let user = try await client.auth.session.user
        guard let email = user.email?.lowercased() else { throw AuthBackendError.missingEmail }

        let accepted: Bool = try await client
            .rpc(SupabaseSchema.RPC.redeemInvite, params: [SupabaseSchema.Column.code: inviteCode.trimmingCharacters(in: .whitespaces)])
            .execute()
            .value
        guard accepted else { throw AuthBackendError.invalidInvite }

        let firstName = user.userMetadata[SupabaseSchema.Column.firstName]?.stringValue
        let lastName = user.userMetadata[SupabaseSchema.Column.lastName]?.stringValue
        let row = NewUserRow(
            email: email,
            username: username,
            authUserID: user.id,
            firstName: firstName,
            lastName: lastName,
            fullName: [firstName, lastName].compactMap { $0 }.joined(separator: " ").nilIfEmpty
        )

        do {
            try await client.from(SupabaseSchema.Table.users).insert(row).execute()
        } catch let error as PostgrestError where error.code == SupabaseSchema.uniqueViolationCode {
            let emailClashed = error.message.contains(SupabaseSchema.Column.email)
            throw emailClashed ? AuthBackendError.emailAlreadyRegistered : AuthBackendError.usernameTaken
        }
    }

    public func sendLinkCode(email: String) async throws {
        try await linkClient.auth.signInWithOTP(email: email, shouldCreateUser: false)
    }

    public func linkExistingAccount(email: String, code: String) async throws {
        let outcome: Result<Void, Error>
        do {
            try await verifyAndLink(email: email, code: code)
            outcome = .success(())
        } catch {
            outcome = .failure(error)
        }
        try? await linkClient.auth.signOut(scope: .local)
        try outcome.get()
    }

    private func verifyAndLink(email: String, code: String) async throws {
        let response = try await linkClient.auth.verifyOTP(email: email, token: code, type: .email)
        guard let secondary = response.session else {
            throw AuthBackendError.invalidCode
        }
        let _: EmptyResponse = try await edgeFunctions.invoke(
            SupabaseSchema.EdgeFunction.linkAccount,
            body: [SupabaseSchema.Column.secondaryAccessToken: secondary.accessToken]
        )
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
