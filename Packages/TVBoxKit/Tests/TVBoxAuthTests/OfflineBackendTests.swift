import Foundation
import Testing
import TVBoxCore
import TVBoxOnboarding
@testable import TVBoxAuth

@MainActor
struct OfflineBackendTests {
    private let validCode = AuthConstants.offlineValidCode
    private let userID = UUID()

    private func account(of backend: OfflineBackend) async throws -> AppUser {
        guard case .account(let user) = try await backend.resolveAccount() else {
            throw AuthBackendError.missingEmail
        }
        return user
    }

    @Test func scenariosStartInTheMatchingState() async throws {
        #expect(try await OfflineBackend(scenario: .signedOut).resolveAccount() == .signedOut)
        #expect(try await OfflineBackend(scenario: .needsAccount).resolveAccount() == .needsAccount)
        #expect(try await account(of: OfflineBackend(scenario: .onboarding)).profileCompletedAt == nil)
        #expect(try await account(of: OfflineBackend(scenario: .ready)).profileCompletedAt != nil)
        #expect(try await account(of: OfflineBackend(scenario: .watching)).profileCompletedAt != nil)
        #expect(try await account(of: OfflineBackend(scenario: .locked)).profileCompletedAt != nil)
    }

    @Test func aValidEmailCodeLeadsToAccountSetup() async throws {
        let backend = OfflineBackend(scenario: .signedOut)
        try await backend.sendEmailOTP(email: "a@b.co")
        try await backend.verifyEmailOTP(email: "a@b.co", code: validCode)
        #expect(try await backend.resolveAccount() == .needsAccount)
    }

    @Test func aWrongEmailCodeIsRejected() async {
        let backend = OfflineBackend(scenario: .signedOut)
        await #expect(throws: AuthBackendError.invalidCode) { try await backend.verifyEmailOTP(email: "a@b.co", code: "000000") }
    }

    @Test func appleSignInLeadsToAccountSetup() async throws {
        let backend = OfflineBackend(scenario: .signedOut)
        try await backend.signInWithApple(idToken: "t", rawNonce: "n", fullName: nil)
        #expect(try await backend.resolveAccount() == .needsAccount)
    }

    @Test func passkeysAreNotAvailableOffline() async {
        let backend = OfflineBackend(scenario: .signedOut)
        let empty = Data()
        let assertion = PasskeyAssertion(
            credentialID: empty, clientDataJSON: empty, authenticatorData: empty, signature: empty, userHandle: empty
        )
        await #expect(throws: AuthBackendError.notConfigured) { _ = try await backend.beginPasskeySignIn() }
        await #expect(throws: AuthBackendError.notConfigured) {
            try await backend.completePasskeySignIn(challengeID: "c", assertion: assertion)
        }
    }

    @Test func addingAPasskeyIsNotAvailableOfflineButDeletingSignsOut() async throws {
        let backend = OfflineBackend(scenario: .ready)
        let registration = PasskeyRegistration(credentialID: Data(), clientDataJSON: Data(), attestationObject: Data())
        await #expect(throws: AuthBackendError.notConfigured) { _ = try await backend.beginPasskeyRegistration() }
        await #expect(throws: AuthBackendError.notConfigured) { try await backend.completePasskeyRegistration(registration) }

        try await backend.deleteAccount()

        #expect(try await backend.resolveAccount() == .signedOut)
    }

    @Test func signingOutReturnsToSignedOut() async throws {
        let backend = OfflineBackend(scenario: .ready)
        try await backend.signOut()
        #expect(try await backend.resolveAccount() == .signedOut)
    }

    @Test func onlyTheReservedUsernameIsTaken() async throws {
        let backend = OfflineBackend(scenario: .needsAccount)
        #expect(try await backend.isUsernameAvailable("new_user"))
        #expect(try await backend.isUsernameAvailable(AuthConstants.offlineTakenUsername) == false)
    }

    @Test func creatingAnAccountGoesStraightIn() async throws {
        let backend = OfflineBackend(scenario: .needsAccount)
        let newAccount = NewAccount(username: "new_user", firstName: "Nia", lastName: "Long", displayName: nil, birthday: .distantPast)
        try await backend.createAccount(newAccount)
        let created = try await account(of: backend)
        #expect(created.firstName == "Nia")
        #expect(created.profileCompletedAt != nil)
    }

    @Test func theSignedInLoginIsTheEmailACodeWentTo() async throws {
        let backend = OfflineBackend(scenario: .signedOut)
        #expect(await backend.signedInLogin() == nil)
        try await backend.verifyEmailOTP(email: "nia@example.com", code: validCode)
        #expect(await backend.signedInLogin() == SignedInLogin(email: "nia@example.com"))
        try await backend.signInWithApple(idToken: "token", rawNonce: "nonce", fullName: nil)
        #expect(await backend.signedInLogin() == SignedInLogin(email: nil))
    }

    @Test func linkingWithAValidCodeSignsIn() async throws {
        let backend = OfflineBackend(scenario: .needsAccount)
        try await backend.sendLinkCode(email: "old@example.com")
        try await backend.linkExistingAccount(email: "old@example.com", code: validCode)
        #expect(try await account(of: backend).profileCompletedAt != nil)
    }

    @Test func linkingWithAWrongCodeIsRejected() async {
        let backend = OfflineBackend(scenario: .needsAccount)
        await #expect(throws: AuthBackendError.invalidCode) {
            try await backend.linkExistingAccount(email: "old@example.com", code: "000000")
        }
    }

    @Test func profileAnswersUpdateTheAccount() async throws {
        let backend = OfflineBackend(scenario: .onboarding)
        try await backend.saveName(userID: userID, firstName: "Ada", lastName: "Lovelace")
        try await backend.saveBirthday(userID: userID, date: .now)
        try await backend.saveDisplayName(userID: userID, displayName: "Countess")
        try await backend.completeProfile(userID: userID)

        let user = try await account(of: backend)
        #expect(user.firstName == "Ada")
        #expect(user.lastName == "Lovelace")
        #expect(user.displayName == "Countess")
        #expect(user.profileCompletedAt != nil)
    }

    @Test func profileAnswersWithoutAnAccountAreIgnored() async throws {
        let backend = OfflineBackend(scenario: .signedOut)
        try await backend.saveName(userID: userID, firstName: "Ada", lastName: "Lovelace")
        #expect(try await backend.resolveAccount() == .signedOut)
    }
}
