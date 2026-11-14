import Foundation
import TVBoxCore
import TVBoxOnboarding

/// Answers sign-in, account, and profile calls from memory so UI tests run offline.
public final class OfflineBackend: AuthBackend, ProfileBackend {
    private var resolution: AccountResolution

    public init(scenario: UITestScenario) {
        resolution = Self.resolution(for: scenario)
    }

    public func resolveAccount() async throws -> AccountResolution { resolution }

    public func signOut() async throws {
        resolution = .signedOut
    }

    public func signInWithApple(idToken: String, rawNonce: String, fullName: PersonNameComponents?) async throws {
        resolution = .needsAccount
    }

    public func beginPasskeySignIn() async throws -> PasskeyChallenge { throw AuthBackendError.notConfigured }

    public func completePasskeySignIn(challengeID: String, assertion: PasskeyAssertion) async throws {
        throw AuthBackendError.notConfigured
    }

    public func sendEmailOTP(email: String) async throws {}

    public func verifyEmailOTP(email: String, code: String) async throws {
        try requireValid(code)
        resolution = .needsAccount
    }

    public func isUsernameAvailable(_ username: String) async throws -> Bool {
        username != AuthConstants.offlineTakenUsername
    }

    public func createAccount(username: String, inviteCode: String) async throws {
        guard inviteCode == AuthConstants.offlineInviteCode else { throw AuthBackendError.invalidInvite }
        resolution = .account(.sample(firstName: nil, lastName: nil, profileCompletedAt: nil))
    }

    public func sendLinkCode(email: String) async throws {}

    public func linkExistingAccount(email: String, code: String) async throws {
        try requireValid(code)
        resolution = .account(.sample())
    }

    public func beginPasskeyRegistration() async throws -> PasskeyRegistrationChallenge { throw AuthBackendError.notConfigured }

    public func completePasskeyRegistration(_ registration: PasskeyRegistration) async throws {
        throw AuthBackendError.notConfigured
    }

    public func deleteAccount() async throws {
        resolution = .signedOut
    }

    public func saveName(userID: UUID, firstName: String, lastName: String) async throws {
        update { $0.firstName = firstName; $0.lastName = lastName }
    }

    public func saveBirthday(userID: UUID, date: Date) async throws {}

    public func saveDisplayName(userID: UUID, displayName: String?) async throws {
        update { $0.displayName = displayName }
    }

    public func completeProfile(userID: UUID) async throws {
        update { $0.profileCompletedAt = .now }
    }

    private static func resolution(for scenario: UITestScenario) -> AccountResolution {
        switch scenario {
        case .signedOut: .signedOut
        case .needsAccount: .needsAccount
        case .onboarding: .account(.sample(firstName: nil, lastName: nil, profileCompletedAt: nil))
        case .ready, .watching, .locked: .account(.sample())
        }
    }

    private func requireValid(_ code: String) throws {
        guard code == AuthConstants.offlineValidCode else { throw AuthBackendError.invalidCode }
    }

    private func update(_ change: (inout AppUser) -> Void) {
        guard case .account(var user) = resolution else { return }
        change(&user)
        resolution = .account(user)
    }
}
