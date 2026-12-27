import AuthenticationServices
import Foundation
import Testing
@testable import TVBoxAuth
import TVBoxCore
import TVBoxOnboarding
import TVBoxTestSupport

@MainActor
struct AuthModelTests {
    @Test func appleSignInWithATokenSignsInAndResolvesTheAccount() async {
        let backend = FakeAuthBackend()
        let model = AuthModel(backend: backend)
        model.prepareAppleSignInRequest(ASAuthorizationAppleIDProvider().createRequest())

        await model.handleAppleSignInResult(.success(AppleCredential(identityToken: Data("token".utf8), fullName: nil)))

        #expect(backend.appleSignIns == ["token"])
        #expect(model.phase == .signedOut)
        #expect(model.signInError == nil)
    }

    @Test func appleSignInWithoutATokenShowsAnError() async {
        let model = AuthModel(backend: FakeAuthBackend())
        model.prepareAppleSignInRequest(ASAuthorizationAppleIDProvider().createRequest())

        await model.handleAppleSignInResult(.success(AppleCredential(identityToken: nil, fullName: nil)))

        #expect(model.signInError != nil)
    }

    @Test func aCancelledAppleSheetIsSilent() async {
        let backend = FakeAuthBackend()
        let model = AuthModel(backend: backend)
        model.prepareAppleSignInRequest(ASAuthorizationAppleIDProvider().createRequest())

        await model.handleAppleSignInResult(.failure(ASAuthorizationError(.canceled)))

        #expect(model.signInError == nil)
        #expect(backend.appleSignIns.isEmpty)
        #expect(model.phase == .loading)
    }

    @Test func noSessionRoutesToSignedOut() async {
        let model = AuthModel(backend: FakeBackendFactory.signedOut())
        await model.resolveAccount()
        #expect(model.phase == .signedOut)
    }

    @Test func failedLookupRoutesToAccountErrorNotSignedOut() async {
        let backend = FakeAuthBackend()
        backend.resolveError = TestError()
        let model = AuthModel(backend: backend)
        await model.resolveAccount()
        guard case .accountError(let message) = model.phase else {
            Issue.record("Expected .accountError, got \(model.phase)")
            return
        }
        #expect(message == "boom")
    }

    @Test func sessionWithoutAccountRoutesToLinkOrCreate() async {
        let backend = FakeAuthBackend()
        backend.resolution = .needsAccount
        let model = AuthModel(backend: backend)
        await model.resolveAccount()
        #expect(model.phase == .linkOrCreate)
    }

    @Test func completeProfileRoutesToReady() async {
        let user = AppUser.sample()
        let backend = FakeAuthBackend()
        backend.resolution = .account(user)
        let model = AuthModel(backend: backend)
        await model.resolveAccount()
        #expect(model.phase == .ready(user))
    }

    @Test func anAccountWithoutANameIsReadyAllTheSame() async {
        let user = AppUser.sample(firstName: nil, lastName: nil)
        let backend = FakeAuthBackend()
        backend.resolution = .account(user)
        let model = AuthModel(backend: backend)
        await model.resolveAccount()
        #expect(model.phase == .ready(user))
    }

    @Test func neverCompletedProfileNeedsABirthday() async {
        let user = AppUser.sample(profileCompletedAt: nil)
        let backend = FakeAuthBackend()
        backend.resolution = .account(user)
        let model = AuthModel(backend: backend)
        await model.resolveAccount()
        #expect(model.phase == .onboarding(user))
    }

    @Test func aNewNameShowsAtOnceAndOnlyForTheMemberSignedIn() async {
        let user = AppUser.sample()
        let backend = FakeAuthBackend()
        let model = AuthModel(backend: backend)
        await model.resolveAccount()
        model.renamed(user)
        #expect(model.phase == .signedOut, "a save that ends after signing out changes nothing")

        backend.resolution = .account(user)
        await model.resolveAccount()
        var renamed = user
        renamed.displayName = "Jo"
        model.renamed(renamed)
        #expect(model.phase == .ready(renamed))
    }

    @Test func retryAfterTransientErrorRoutesToReady() async {
        let backend = FakeAuthBackend()
        backend.resolveError = TestError()
        let model = AuthModel(backend: backend)
        await model.resolveAccount()
        guard case .accountError = model.phase else {
            Issue.record("Expected initial .accountError, got \(model.phase)")
            return
        }

        let user = AppUser.sample()
        backend.resolveError = nil
        backend.resolution = .account(user)
        await model.resolveAccount()
        #expect(model.phase == .ready(user))
    }

    @Test func passkeySuccessCompletesAndResolvesAccount() async {
        let user = AppUser.sample()
        let backend = FakeAuthBackend()
        backend.resolution = .account(user)
        let model = AuthModel(backend: backend)

        await model.signInWithPasskey { _ in .sample }

        #expect(backend.completedPasskeyChallengeIDs == ["challenge-1"])
        #expect(model.phase == .ready(user))
        #expect(model.signInError == nil)
    }

    @Test func cancelledPasskeyIsSilent() async {
        let backend = FakeAuthBackend()
        let model = AuthModel(backend: backend)

        await model.signInWithPasskey { _ in throw ASAuthorizationError(.canceled) }

        #expect(model.signInError == nil)
        #expect(backend.completedPasskeyChallengeIDs.isEmpty)
    }

    @Test func aPasskeyIOSCannotUseOffersTheOtherWays() async {
        let model = AuthModel(backend: FakeAuthBackend())

        await model.signInWithPasskey { _ in throw ASAuthorizationError(.failed) }

        #expect(model.signInError == "Couldn't use a passkey right now. Continue with Apple or email instead.")
    }

    @Test func anAppleSheetThatFailsOffersEmail() async {
        let model = AuthModel(backend: FakeAuthBackend())
        model.prepareAppleSignInRequest(ASAuthorizationAppleIDProvider().createRequest())

        await model.handleAppleSignInResult(.failure(ASAuthorizationError(.failed)))

        #expect(model.signInError == "Couldn't sign in with Apple right now. Try again, or continue with email.")
    }

    @Test func passkeyAuthorizationFailureSurfacesError() async {
        let model = AuthModel(backend: FakeAuthBackend())

        await model.signInWithPasskey { _ in throw TestError() }

        #expect(model.signInError == "boom")
    }

    @Test func passkeyServerFailureSurfacesError() async {
        let backend = FakeAuthBackend()
        backend.signInError = BackendError.server("Passkey not recognized.")
        let model = AuthModel(backend: backend)

        await model.signInWithPasskey { _ in .sample }

        #expect(model.signInError == "Passkey not recognized.")
    }

    @Test func aSavedPasskeyOfferedOnArrivalSignsIn() async {
        let user = AppUser.sample()
        let backend = FakeAuthBackend()
        backend.resolution = .account(user)
        let model = AuthModel(backend: backend)

        await model.offerSavedPasskey { _ in .sample }

        #expect(model.phase == .ready(user))
    }

    @Test func noSavedPasskeyOrNoServerKeepsTheOfferQuiet() async {
        let backend = FakeAuthBackend()
        let model = AuthModel(backend: backend)

        await model.offerSavedPasskey { _ in throw TestError() }
        #expect(model.signInError == nil)

        backend.signInError = TestError()
        let unreachable = AuthModel(backend: backend)
        await unreachable.offerSavedPasskey { _ in .sample }
        #expect(unreachable.signInError == nil)
        #expect(backend.completedPasskeyChallengeIDs.isEmpty)
    }

    @Test func emailOTPSendSuccessReturnsTrue() async {
        let backend = FakeAuthBackend()
        let model = AuthModel(backend: backend)
        let sent = await model.sendEmailOTP(email: "a@b.co")
        #expect(sent)
        #expect(backend.sentSignInCodes == ["a@b.co"])
        #expect(model.signInError == nil)
    }

    @Test func emailOTPSendFailureSurfacesError() async {
        let backend = FakeAuthBackend()
        backend.signInError = TestError()
        let model = AuthModel(backend: backend)
        let sent = await model.sendEmailOTP(email: "a@b.co")
        #expect(!sent)
        #expect(model.signInError == "boom")
    }

    @Test func verifyEmailOTPSuccessResolvesAccount() async {
        let user = AppUser.sample()
        let backend = FakeAuthBackend()
        backend.resolution = .account(user)
        let model = AuthModel(backend: backend)
        await model.verifyEmailOTP(email: "a@b.co", code: "123456")
        #expect(backend.verifiedSignInCodes == ["a@b.co:123456"])
        #expect(model.phase == .ready(user))
    }

    @Test func theLaunchReadsTheSessionOnceHoweverManyAskWhoIsSignedIn() async {
        let user = AppUser.sample()
        let backend = FakeAuthBackend()
        backend.resolution = .account(user)
        let model = AuthModel(backend: backend)

        async let first = model.signedInUser()
        async let second = model.signedInUser()

        #expect(await [first, second] == [user, user])
        await model.signOut()
        #expect(await model.signedInUser() == nil)
    }

    @Test func verifyEmailOTPFailureKeepsPhaseAndSurfacesError() async {
        let backend = FakeAuthBackend()
        backend.signInError = TestError()
        let model = AuthModel(backend: backend)
        await model.verifyEmailOTP(email: "a@b.co", code: "000000")
        #expect(model.signInError == "boom")
        #expect(model.phase == .loading)
    }

    @Test func signOutReturnsToSignedOut() async {
        let backend = FakeAuthBackend()
        backend.resolution = .account(AppUser.sample())
        let model = AuthModel(backend: backend)
        await model.resolveAccount()
        await model.signOut()
        #expect(model.phase == .signedOut)
        #expect(backend.signOutCalls == 1)
    }

    @Test func completingAccountSetupReResolvesTheAccount() async {
        let user = AppUser.sample()
        let backend = FakeAuthBackend()
        backend.resolution = .needsAccount
        let model = AuthModel(backend: backend)
        await model.resolveAccount()
        #expect(model.phase == .linkOrCreate)

        backend.resolution = .account(user)
        await model.makeAccountSetupModel().linkAccount(email: "a@b.co", code: "123456")
        #expect(model.phase == .ready(user))
    }

    @Test func someoneWhoMakesAnAccountIsNewUntilTheyreWelcomedAndLinkingOneIsNot() async {
        let backend = FakeAuthBackend()
        backend.resolution = .account(.sample())
        let model = AuthModel(backend: backend)
        await model.makeAccountSetupModel().linkAccount(email: "a@b.co", code: "123456")
        #expect(!model.isNewMember)

        let setup = model.makeAccountSetupModel()
        setup.username = "ada_l"
        setup.pickBirthday(.distantPast)
        await setup.createAccount()
        #expect(model.isNewMember)
        model.welcomed()
        #expect(!model.isNewMember)

        await setup.createAccount()
        await model.signOut()
        #expect(!model.isNewMember)
    }

    @Test func onlyTheReadyPhaseCountsAsReady() {
        #expect(AuthPhase.ready(.sample()).isReady)
        #expect(!AuthPhase.loading.isReady)
        #expect(!AuthPhase.signedOut.isReady)
        #expect(!AuthPhase.linkOrCreate.isReady)
    }
}

private enum FakeBackendFactory {
    @MainActor static func signedOut() -> FakeAuthBackend {
        FakeAuthBackend()
    }
}

extension AuthModelTests {
    @Test func aSavedPasskeyIsOfferedOnlyOncePerLaunch() async {
        let backend = FakeAuthBackend()
        let model = AuthModel(backend: backend)
        var offers = 0

        await model.offerSavedPasskey { _ in
            offers += 1
            throw TestError()
        }
        await model.offerSavedPasskey { _ in
            offers += 1
            return .sample
        }

        #expect(offers == 1)
        #expect(backend.completedPasskeyChallengeIDs.isEmpty)
    }

    @Test func aSecondSignInWhileOneRunsIsIgnored() async {
        let model = AuthModel(backend: FakeAuthBackend())
        var innerAsked = false
        var method: SignInMethod?

        await model.signInWithPasskey { _ in
            method = model.signingInWith
            await model.signInWithPasskey { _ in
                innerAsked = true
                throw TestError()
            }
            throw TestError()
        }

        #expect(method == .passkey)
        #expect(!innerAsked)
    }

    @Test func aSignInShowsItIsWorkingAndAnOldErrorCanBeCleared() async {
        let model = AuthModel(backend: FakeAuthBackend())
        var busyWhileAsking = false

        await model.signInWithPasskey { _ in
            busyWhileAsking = model.isSigningIn
            throw TestError()
        }

        #expect(busyWhileAsking)
        #expect(!model.isSigningIn)
        #expect(model.signingInWith == nil)
        #expect(model.signInError != nil)
        model.dismissSignInError()
        #expect(model.signInError == nil)
    }
}
