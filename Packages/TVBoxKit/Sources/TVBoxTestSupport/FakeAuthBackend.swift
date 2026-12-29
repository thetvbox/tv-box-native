import Foundation
import Supabase
import TVBoxAuth
import TVBoxCore
import TVBoxOnboarding

public final class FakeAuthBackend: AuthBackend, @unchecked Sendable {
    public var resolution: AccountResolution = .signedOut
    public var resolveError: (any Error)?
    public var passkeyChallenge = PasskeyChallenge(id: "challenge-1", challenge: Data("challenge".utf8))
    public var signInError: (any Error)?
    public var takenUsernames: Set<String> = []
    public var availabilityError: (any Error)?
    public var availabilityGate: AsyncGate?
    public var createAccountError: (any Error)?
    public var createGate: AsyncGate?
    /// Answers as the database does when a name reads as a word it refuses.
    public var refusesNames = false
    public var login: SignedInLogin?
    public var linkError: (any Error)?
    public var registrationChallenge = PasskeyRegistrationChallenge(
        challenge: Data("register".utf8),
        userID: Data("user".utf8),
        userName: "ada"
    )
    public var settingsError: (any Error)?
    public var passkeys: [Passkey] = []
    public var logins: [LinkedLogin] = []
    public var removalGate: AsyncGate?
    public private(set) var registeredPasskeys: [PasskeyRegistration] = []
    public private(set) var deleteAccountCalls = 0

    public private(set) var completedPasskeyChallengeIDs: [String] = []
    public private(set) var checkedUsernames: [String] = []
    public private(set) var createdAccounts: [NewAccount] = []
    public private(set) var sentSignInCodes: [String] = []
    public private(set) var verifiedSignInCodes: [String] = []
    public private(set) var sentLinkCodes: [String] = []
    public private(set) var linkedAccounts: [String] = []
    public private(set) var appleSignIns: [String] = []
    public private(set) var signOutCalls = 0

    public init() {}

    public func resolveAccount() async throws -> AccountResolution {
        if let resolveError { throw resolveError }
        return resolution
    }

    public func signInWithApple(idToken: String, rawNonce: String, fullName: PersonNameComponents?) async throws {
        if let signInError { throw signInError }
        appleSignIns.append(idToken)
    }

    public func beginPasskeySignIn() async throws -> PasskeyChallenge {
        if let signInError { throw signInError }
        return passkeyChallenge
    }

    public func completePasskeySignIn(challengeID: String, assertion: PasskeyAssertion) async throws {
        if let signInError { throw signInError }
        completedPasskeyChallengeIDs.append(challengeID)
    }

    public func sendEmailOTP(email: String) async throws {
        if let signInError { throw signInError }
        sentSignInCodes.append(email)
    }

    public func verifyEmailOTP(email: String, code: String) async throws {
        if let signInError { throw signInError }
        verifiedSignInCodes.append("\(email):\(code)")
    }

    public func isUsernameAvailable(_ username: String) async throws -> Bool {
        checkedUsernames.append(username)
        await availabilityGate?.wait()
        if let availabilityError { throw availabilityError }
        return !takenUsernames.contains(username)
    }

    public func signedInLogin() async -> SignedInLogin? {
        login
    }

    public func createAccount(_ account: NewAccount) async throws {
        await createGate?.wait()
        if let createAccountError { throw createAccountError }
        if refusesNames, account.names != .none { throw PostgrestError(code: "23514", message: SupabaseSchema.objectionableText) }
        createdAccounts.append(account)
    }

    public func sendLinkCode(email: String) async throws {
        if let linkError { throw linkError }
        sentLinkCodes.append(email)
    }

    public func linkExistingAccount(email: String, code: String) async throws {
        if let linkError { throw linkError }
        linkedAccounts.append("\(email):\(code)")
    }

    public func beginPasskeyRegistration() async throws -> PasskeyRegistrationChallenge {
        if let settingsError { throw settingsError }
        return registrationChallenge
    }

    public func completePasskeyRegistration(_ registration: PasskeyRegistration) async throws {
        if let settingsError { throw settingsError }
        registeredPasskeys.append(registration)
    }

    public func fetchPasskeys() async throws -> [Passkey] {
        if let settingsError { throw settingsError }
        return passkeys
    }

    public func removePasskey(id: UUID) async throws {
        await removalGate?.wait()
        if let settingsError { throw settingsError }
        passkeys.removeAll { $0.id == id }
    }

    public func fetchLogins() async throws -> [LinkedLogin] {
        logins
    }

    public func deleteAccount() async throws {
        deleteAccountCalls += 1
        if let settingsError { throw settingsError }
        resolution = .signedOut
    }

    public func signOut() async throws {
        signOutCalls += 1
    }
}
