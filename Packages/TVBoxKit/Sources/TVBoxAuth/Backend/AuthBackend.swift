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
    func isUsernameAvailable(_ username: String) async throws -> Bool
    func createAccount(username: String, inviteCode: String) async throws
    func sendLinkCode(email: String) async throws
    func linkExistingAccount(email: String, code: String) async throws
}

public typealias AuthBackend = SessionBackend & SignInBackend & AccountBackend
