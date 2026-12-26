import AuthenticationServices
import Foundation
import Observation
import TVBoxCore
import TVBoxOnboarding

/// Root auth state machine; RootView switches on `phase` directly.
@MainActor
@Observable
public final class AuthModel {
    public private(set) var phase: AuthPhase = .loading
    public private(set) var signInError: String?
    /// The way a sign-in is under way, so its own button shows it's working and the others wait.
    public private(set) var signingInWith: SignInMethod?

    private let session: SessionBackend
    private let signIn: SignInBackend
    private let account: AccountBackend
    private let settings: AccountSettingsBackend
    private var appleSignIn = AppleSignInCoordinator()
    private var offeredSavedPasskey = false
    @ObservationIgnored private var launching: Task<Void, Never>?

    public init(session: SessionBackend, signIn: SignInBackend, account: AccountBackend, settings: AccountSettingsBackend) {
        self.session = session
        self.signIn = signIn
        self.account = account
        self.settings = settings
    }

    public convenience init(backend: AuthBackend = UnconfiguredAuthBackend()) {
        self.init(session: backend, signIn: backend, account: backend, settings: backend)
    }

    public func prepareAppleSignInRequest(_ request: ASAuthorizationAppleIDRequest) {
        appleSignIn.prepare(request)
    }

    /// True while any sign-in is talking to the server.
    public var isSigningIn: Bool { signingInWith != nil }

    public func handleAppleSignInResult(_ result: Result<AppleCredential, Error>) async {
        await attemptSignIn(.apple) {
            guard let payload = try appleSignIn.payload(from: result) else { return false }
            try await signIn.signInWithApple(idToken: payload.idToken, rawNonce: payload.rawNonce, fullName: payload.fullName)
            return true
        }
    }

    /// Returns whether the code was sent.
    @discardableResult
    public func sendEmailOTP(email: String) async -> Bool {
        signInError = nil
        do {
            try await signIn.sendEmailOTP(email: email)
            return true
        } catch {
            signInError = AuthErrorMessage.message(for: error)
            return false
        }
    }

    public func verifyEmailOTP(email: String, code: String) async {
        await attemptSignIn(.email) {
            try await signIn.verifyEmailOTP(email: email, code: code)
            return true
        }
    }

    /// Signs in with a passkey assertion from the supplied authorizer.
    public func signInWithPasskey(authorize: (PasskeyChallenge) async throws -> PasskeyAssertion) async {
        await attemptSignIn(.passkey) {
            let challenge = try await signIn.beginPasskeySignIn()
            let assertion = try await authorize(challenge)
            try await signIn.completePasskeySignIn(challengeID: challenge.id, assertion: assertion)
            return true
        }
    }

    /// Offers a passkey already saved for TV Box without being asked; stays quiet when there's none or the server can't start one.
    public func offerSavedPasskey(authorize: (PasskeyChallenge) async throws -> PasskeyAssertion) async {
        // Once per launch: after signing out, the welcome screen waits to be asked instead of putting up the sheet again.
        guard !offeredSavedPasskey else { return }
        offeredSavedPasskey = true
        let challenge: PasskeyChallenge
        let assertion: PasskeyAssertion
        do {
            challenge = try await signIn.beginPasskeySignIn()
            assertion = try await authorize(challenge)
        } catch {
            return
        }
        await attemptSignIn(.passkey) {
            try await signIn.completePasskeySignIn(challengeID: challenge.id, assertion: assertion)
            return true
        }
    }

    /// Resolves the current session to an auth phase.
    public func resolveAccount() async {
        phase = .loading
        do {
            switch try await session.resolveAccount() {
            case .signedOut:
                phase = .signedOut
            case .needsAccount:
                phase = .linkOrCreate
            case .account(let user):
                let missing = Self.missingRequiredSteps(for: user)
                phase = missing.isEmpty ? .ready(user) : .onboarding(user, missingSteps: missing)
            }
        } catch {
            phase = .accountError(message: AuthErrorMessage.message(for: error))
        }
    }

    /// Resolves the session once at launch, whether a screen, a push button, or Siri asks first; later askers wait for the same answer.
    public func resolveAtLaunch() async {
        if let launching { return await launching.value }
        guard phase == .loading else { return }
        let launch = Task { await resolveAccount() }
        launching = launch
        await launch.value
        launching = nil
    }

    /// The member, once the session has been read; nil while nobody is signed in and set up.
    public func signedInUser() async -> AppUser? {
        await resolveAtLaunch()
        guard case .ready(let user) = phase else { return nil }
        return user
    }

    public func makeAccountSetupModel() -> AccountSetupModel {
        AccountSetupModel(backend: account) { [weak self] in
            await self?.resolveAccount()
        }
    }

    /// Settings' passkey and delete-account actions; a deleted account signs out here.
    public func makeAccountSettingsModel() -> AccountSettingsModel {
        AccountSettingsModel(backend: settings) { [weak self] in
            await self?.signOut()
        }
    }

    /// Ends the session here even when the server can't be reached, since the member asked to leave.
    public func signOut() async {
        let session = session
        try? await Deadline.run(within: Deadline.signOut) { try await session.signOut() }
        phase = .signedOut
    }

    /// Lists the required onboarding steps the user still has to complete.
    static func missingRequiredSteps(for user: AppUser) -> [OnboardingStep] {
        var steps: [OnboardingStep] = []
        if user.firstName == nil || user.lastName == nil { steps.append(.name) }
        if user.profileCompletedAt == nil { steps.append(.birthday) }
        return steps
    }

    /// Clears an old sign-in error, so a new screen or a new address starts clean.
    public func dismissSignInError() {
        signInError = nil
    }

    /// Runs one sign-in attempt and re-resolves the account on success; a second tap while one runs is ignored.
    private func attemptSignIn(_ method: SignInMethod, _ attempt: () async throws -> Bool) async {
        guard signingInWith == nil else { return }
        signInError = nil
        signingInWith = method
        defer { signingInWith = nil }
        do {
            guard try await attempt() else { return }
            await resolveAccount()
        } catch let error as ASAuthorizationError where error.code == .canceled {
            return
        } catch {
            signInError = AuthErrorMessage.message(for: error)
        }
    }
}

/// The ways to sign in.
public enum SignInMethod: Sendable {
    case apple
    case passkey
    case email
}
