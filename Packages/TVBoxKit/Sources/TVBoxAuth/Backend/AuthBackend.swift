import Foundation

/// Resolves the current session to an account and ends it.
public protocol SessionBackend: Sendable {
    /// Throws when the lookup fails.
    func resolveAccount() async throws -> AccountResolution
    func signOut() async throws
}

/// Every way of establishing a session: Apple, passkey, or email one-time code.
public protocol SignInBackend: Sendable {
    func signInWithApple(idToken: String, rawNonce: String, fullName: PersonNameComponents?) async throws
    func beginPasskeySignIn() async throws -> PasskeyChallenge
    func completePasskeySignIn(challengeID: String, assertion: PasskeyAssertion) async throws
    func sendEmailOTP(email: String) async throws
    func verifyEmailOTP(email: String, code: String) async throws
}

/// Creates a new account, or links the signed-in identity to an existing one.
public protocol AccountBackend: Sendable {
    /// The sign-in that has no account yet; nil when there's no session.
    func signedInLogin() async -> SignedInLogin?
    func isUsernameAvailable(_ username: String) async throws -> Bool
    /// Creates the account with its profile, so a new member goes straight in.
    func createAccount(_ account: NewAccount) async throws
    func sendLinkCode(email: String) async throws
    func linkExistingAccount(email: String, code: String) async throws
}

/// What a signed-in member sees and changes about their account in Settings: their passkeys, or deleting it for good.
public protocol AccountSettingsBackend: Sendable {
    func beginPasskeyRegistration() async throws -> PasskeyRegistrationChallenge
    func completePasskeyRegistration(_ registration: PasskeyRegistration) async throws
    func fetchPasskeys() async throws -> [Passkey]
    func removePasskey(id: UUID) async throws
    /// Sign in with Apple and the emails codes go to, for this account.
    func fetchLogins() async throws -> [LinkedLogin]
    /// Deletes the account everywhere, the web app included, along with every login tied to it.
    func deleteAccount() async throws
}

public typealias AuthBackend = SessionBackend & SignInBackend & AccountBackend & AccountSettingsBackend
