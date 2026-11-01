import Foundation
import TVBoxAuth

/// Configurable fake that records the calls it receives.
public final class FakeAuthBackend: AuthBackend, @unchecked Sendable {
    public var resolution: AccountResolution = .signedOut
    public var resolveError: (any Error)?
    public var passkeyChallenge = PasskeyChallenge(id: "challenge-1", challenge: Data("challenge".utf8))
    public var signInError: (any Error)?
    public var usernameIsAvailable = true
    public var availabilityError: (any Error)?
    public var availabilityGate: AsyncGate?
    public var createAccountError: (any Error)?
    public var linkError: (any Error)?

    public private(set) var completedPasskeyChallengeIDs: [String] = []
    public private(set) var checkedUsernames: [String] = []
    public private(set) var createdUsernames: [String] = []
    public private(set) var redeemedInviteCodes: [String] = []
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
    }

    public func verifyEmailOTP(email: String, code: String) async throws {
        if let signInError { throw signInError }
    }

    public func isUsernameAvailable(_ username: String) async throws -> Bool {
        checkedUsernames.append(username)
        await availabilityGate?.wait()
        if let availabilityError { throw availabilityError }
        return usernameIsAvailable
    }

    public func createAccount(username: String, inviteCode: String) async throws {
        if let createAccountError { throw createAccountError }
        redeemedInviteCodes.append(inviteCode)
        createdUsernames.append(username)
    }

    public func sendLinkCode(email: String) async throws {
        if let linkError { throw linkError }
        sentLinkCodes.append(email)
    }

    public func linkExistingAccount(email: String, code: String) async throws {
        if let linkError { throw linkError }
        linkedAccounts.append("\(email):\(code)")
    }

    public func signOut() async throws {
        signOutCalls += 1
    }
}
