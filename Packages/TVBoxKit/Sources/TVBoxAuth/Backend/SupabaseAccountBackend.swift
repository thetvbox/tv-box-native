import Foundation
import Supabase
import TVBoxCore
import TVBoxOnboarding

/// Creates the account and profile for a new session, or links it to an existing account verified on a second session.
public final class SupabaseAccountBackend: AccountBackend {
    private let client: SupabaseClient
    private let linkClient: SupabaseClient
    private let edgeFunctions: EdgeFunctionClient
    private let profile: ProfileBackend
    private let appCheck: any AppCheck

    public init(client: SupabaseClient, linkClient: SupabaseClient, appCheck: any AppCheck) {
        self.client = client
        self.linkClient = linkClient
        edgeFunctions = EdgeFunctionClient(client: client)
        profile = SupabaseProfileBackend(client: client)
        self.appCheck = appCheck
    }

    public func isUsernameAvailable(_ username: String) async throws -> Bool {
        try await client
            .rpc(SupabaseSchema.RPC.usernameAvailable, params: [SupabaseSchema.Column.candidate: username])
            .execute()
            .value
    }

    public func signedInLogin() async -> SignedInLogin? {
        guard let user = try? await client.auth.session.user else { return nil }
        let email = user.email?.lowercased() ?? ""
        return SignedInLogin(
            email: email.isEmpty ? nil : email,
            firstName: user.userMetadata[SupabaseSchema.Column.firstName]?.stringValue,
            lastName: user.userMetadata[SupabaseSchema.Column.lastName]?.stringValue
        )
    }

    public func createAccount(_ account: NewAccount) async throws {
        guard AuthConstants.isValidUsername(account.username) else { throw AuthBackendError.invalidUsername }

        let user = try await client.auth.session.user
        // Apple leaves some emails out, and the database then gives the account one of its own.
        let email = user.email?.lowercased() ?? ""

        let row = NewUserRow(
            id: UUID(),
            email: email,
            username: account.username,
            authUserID: user.id,
            firstName: account.names.first,
            lastName: account.names.last,
            fullName: account.names.full
        )
        await appCheck.confirm()
        do {
            try await client.from(SupabaseSchema.Table.users).insert(row).execute()
        } catch let error as PostgrestError where error.hint == SupabaseSchema.appCheckHint {
            throw AuthBackendError.appNotConfirmed
        } catch let error as PostgrestError where error.code == SupabaseSchema.uniqueViolationCode {
            let emailClashed = error.message.contains(SupabaseSchema.Column.email)
            throw emailClashed ? AuthBackendError.emailAlreadyRegistered : AuthBackendError.usernameTaken
        }
        // The account exists now; if the birthday doesn't save, signing in asks for it again rather than failing here.
        try? await finishProfile(userID: row.id, birthday: account.birthday)
    }

    /// Saves the birthday, then marks the profile complete, so an incomplete one is never marked done.
    private func finishProfile(userID: UUID, birthday: Date) async throws {
        try await profile.saveBirthday(userID: userID, date: birthday)
        try await profile.completeProfile(userID: userID)
    }

    public func sendLinkCode(email: String) async throws {
        do {
            try await linkClient.auth.signInWithOTP(email: email, shouldCreateUser: false)
        } catch let error as AuthError where error.errorCode == .otpDisabled {
            // Supabase's answer when nobody has signed in with that email.
            throw AuthBackendError.noAccountWithEmail
        }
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
