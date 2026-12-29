import Foundation
import Testing
@testable import TVBoxAuth
import TVBoxOnboarding

struct UnconfiguredAuthBackendTests {
    private let backend = UnconfiguredAuthBackend()

    @Test func resolvesToSignedOut() async throws {
        #expect(try await backend.resolveAccount() == .signedOut)
    }

    @Test func signingOutSucceeds() async throws {
        try await backend.signOut()
    }

    @Test func everySignInIsRejected() async {
        await #expect(throws: AuthBackendError.notConfigured) { try await backend.sendEmailOTP(email: "a@b.co") }
        await #expect(throws: AuthBackendError.notConfigured) { try await backend.verifyEmailOTP(email: "a@b.co", code: "1") }
        await #expect(throws: AuthBackendError.notConfigured) { _ = try await backend.beginPasskeySignIn() }
        await #expect(throws: AuthBackendError.notConfigured) {
            try await backend.signInWithApple(idToken: "t", rawNonce: "n", fullName: nil)
        }
        await #expect(throws: AuthBackendError.notConfigured) {
            try await backend.completePasskeySignIn(challengeID: "c", assertion: .sample)
        }
    }

    @Test func everyAccountActionIsRejected() async {
        await #expect(throws: AuthBackendError.notConfigured) { _ = try await backend.isUsernameAvailable("abc") }
        let account = NewAccount(username: "abc", names: .none, birthday: .now)
        await #expect(throws: AuthBackendError.notConfigured) { try await backend.createAccount(account) }
        #expect(await backend.signedInLogin() == nil)
        await #expect(throws: AuthBackendError.notConfigured) { try await backend.sendLinkCode(email: "a@b.co") }
        await #expect(throws: AuthBackendError.notConfigured) { try await backend.linkExistingAccount(email: "a@b.co", code: "1") }
        let registration = PasskeyRegistration(credentialID: Data(), clientDataJSON: Data(), attestationObject: Data())
        await #expect(throws: AuthBackendError.notConfigured) { _ = try await backend.beginPasskeyRegistration() }
        await #expect(throws: AuthBackendError.notConfigured) { try await backend.completePasskeyRegistration(registration) }
        await #expect(throws: AuthBackendError.notConfigured) { _ = try await backend.fetchPasskeys() }
        await #expect(throws: AuthBackendError.notConfigured) { try await backend.removePasskey(id: UUID()) }
        await #expect(throws: AuthBackendError.notConfigured) { _ = try await backend.fetchLogins() }
        await #expect(throws: AuthBackendError.notConfigured) { try await backend.deleteAccount() }
    }
}
