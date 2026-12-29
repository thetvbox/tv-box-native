import Foundation

/// Reports "signed out" and rejects every sign-in; used by previews.
public nonisolated struct UnconfiguredAuthBackend: AuthBackend {
    public init() {}

    public func resolveAccount() async throws -> AccountResolution { .signedOut }
    public func signOut() async throws {}
    public func signInWithApple(idToken: String, rawNonce: String, fullName: PersonNameComponents?) async throws {
        throw AuthBackendError.notConfigured
    }
    public func beginPasskeySignIn() async throws -> PasskeyChallenge { throw AuthBackendError.notConfigured }
    public func completePasskeySignIn(challengeID: String, assertion: PasskeyAssertion) async throws {
        throw AuthBackendError.notConfigured
    }
    public func sendEmailOTP(email: String) async throws { throw AuthBackendError.notConfigured }
    public func verifyEmailOTP(email: String, code: String) async throws { throw AuthBackendError.notConfigured }
    public func isUsernameAvailable(_ username: String) async throws -> Bool { throw AuthBackendError.notConfigured }
    public func signedInLogin() async -> SignedInLogin? { nil }
    public func createAccount(_ account: NewAccount) async throws { throw AuthBackendError.notConfigured }
    public func sendLinkCode(email: String) async throws { throw AuthBackendError.notConfigured }
    public func linkExistingAccount(email: String, code: String) async throws { throw AuthBackendError.notConfigured }
    public func beginPasskeyRegistration() async throws -> PasskeyRegistrationChallenge { throw AuthBackendError.notConfigured }
    public func completePasskeyRegistration(_ registration: PasskeyRegistration) async throws { throw AuthBackendError.notConfigured }
    public func fetchPasskeys() async throws -> [Passkey] { throw AuthBackendError.notConfigured }
    public func removePasskey(id: UUID) async throws { throw AuthBackendError.notConfigured }
    public func fetchLogins() async throws -> [LinkedLogin] { throw AuthBackendError.notConfigured }
    public func deleteAccount() async throws { throw AuthBackendError.notConfigured }
}
