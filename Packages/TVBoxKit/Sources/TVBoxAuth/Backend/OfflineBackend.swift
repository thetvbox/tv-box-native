import Foundation
import TVBoxCore
import TVBoxOnboarding

/// Answers sign-in, account, and profile calls from memory so UI tests run offline.
public final class OfflineBackend: AuthBackend, ProfileBackend {
    private var resolution: AccountResolution
    /// The address the last emailed code went to; nil after Sign in with Apple, which can keep it private.
    private var signedInEmail: String?
    /// What Settings lists for a member who has been here a while; a new one has none yet.
    private var passkeys: [Passkey]
    private let faults: OfflineFaults

    public init(scenario: UITestScenario, faults: OfflineFaults = OfflineFaults()) {
        resolution = Self.resolution(for: scenario)
        passkeys = scenario == .watching ? [Self.savedPasskey] : []
        self.faults = faults
    }

    public func resolveAccount() async throws -> AccountResolution {
        try await faults.failIfAsked()
        return resolution
    }

    public func signOut() async throws {
        try await faults.failIfAsked()
        resolution = .signedOut
    }

    public func signInWithApple(idToken: String, rawNonce: String, fullName: PersonNameComponents?) async throws {
        try await faults.failIfAsked()
        signedInEmail = nil
        resolution = .needsAccount
    }

    public func beginPasskeySignIn() async throws -> PasskeyChallenge {
        try await faults.failIfAsked()
        throw AuthBackendError.notConfigured
    }

    public func completePasskeySignIn(challengeID: String, assertion: PasskeyAssertion) async throws {
        try await faults.failIfAsked()
        throw AuthBackendError.notConfigured
    }

    public func sendEmailOTP(email: String) async throws {
        try await faults.failIfAsked()
    }

    public func verifyEmailOTP(email: String, code: String) async throws {
        try await faults.failIfAsked()
        try requireValid(code)
        signedInEmail = email
        resolution = .needsAccount
    }

    public func isUsernameAvailable(_ username: String) async throws -> Bool {
        try await faults.failIfAsked()
        return username != AuthConstants.offlineTakenUsername
    }

    public func signedInLogin() async -> SignedInLogin? {
        guard resolution != .signedOut else { return nil }
        // As for real, only Sign in with Apple shares a name.
        return signedInEmail.map { SignedInLogin(email: $0) } ?? SignedInLogin(email: nil, firstName: "Jordan", lastName: "Lee")
    }

    public func createAccount(_ account: NewAccount) async throws {
        try await faults.failIfAsked()
        resolution = .account(.sample(firstName: account.names.first, lastName: account.names.last))
    }

    public func sendLinkCode(email: String) async throws {
        try await faults.failIfAsked()
    }

    public func linkExistingAccount(email: String, code: String) async throws {
        try await faults.failIfAsked()
        try requireValid(code)
        resolution = .account(.sample())
    }

    public func beginPasskeyRegistration() async throws -> PasskeyRegistrationChallenge { throw AuthBackendError.notConfigured }

    public func fetchPasskeys() async throws -> [Passkey] {
        try await faults.failIfAsked()
        return passkeys
    }

    public func removePasskey(id: UUID) async throws {
        try await faults.failIfAsked()
        passkeys.removeAll { $0.id == id }
    }

    public func fetchLogins() async throws -> [LinkedLogin] {
        try await faults.failIfAsked()
        return [LinkedLogin(provider: .apple, email: nil), LinkedLogin(provider: .email, email: "jordan@example.com")]
    }

    public func completePasskeyRegistration(_ registration: PasskeyRegistration) async throws {
        try await faults.failIfAsked()
        throw AuthBackendError.notConfigured
    }

    public func deleteAccount() async throws {
        try await faults.failIfAsked()
        resolution = .signedOut
    }

    public func saveNames(userID: UUID, names: ProfileNames, username: String?) async throws {
        try await faults.failIfAsked()
        update {
            $0.username = username ?? $0.username
            $0.firstName = names.first
            $0.lastName = names.last
            $0.displayName = names.display
        }
    }

    public func saveBirthday(userID: UUID, date: Date) async throws {
        try await faults.failIfAsked()
    }

    public func completeProfile(userID: UUID) async throws {
        try await faults.failIfAsked()
        update { $0.profileCompletedAt = .now }
    }

    /// Made a while ago and kept in Apple Passwords, as most are.
    private static let savedPasskey = Passkey(
        id: UUID(), credentialID: "sample", keeperID: UUID(uuidString: "fbfc3007-154e-4ecc-8c0b-6e020557d7bd"),
        createdAt: .now.addingTimeInterval(-AuthConstants.offlinePasskeyAge), lastUsedAt: .now
    )

    private static func resolution(for scenario: UITestScenario) -> AccountResolution {
        switch scenario {
        case .signedOut, .browsing: .signedOut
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
