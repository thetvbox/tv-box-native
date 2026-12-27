import AuthenticationServices
import Foundation
import Testing
import TVBoxAuth
import TVBoxCore
import TVBoxTestSupport

@MainActor
struct AccountSettingsModelTests {
    private let registration = PasskeyRegistration(credentialID: Data([1]), clientDataJSON: Data([2]), attestationObject: Data([3]))

    private func makeModel(_ backend: FakeAuthBackend, deleted: DeletionLog = DeletionLog()) -> AccountSettingsModel {
        AccountSettingsModel(backend: backend) { deleted.count += 1 }
    }

    @Test func addingAPasskeyRegistersWhatIOSMadeForTheServersChallenge() async {
        let backend = FakeAuthBackend()
        let model = makeModel(backend)
        var askedFor: PasskeyRegistrationChallenge?

        await model.addPasskey { challenge in
            askedFor = challenge
            return registration
        }

        #expect(askedFor == backend.registrationChallenge)
        #expect(backend.registeredPasskeys == [registration])
        #expect(model.addedPasskey)
        #expect(!model.isAddingPasskey)
        model.dismissAddedPasskey()
        #expect(!model.addedPasskey)
    }

    @Test func cancellingTheSystemSheetSaysNothing() async {
        let backend = FakeAuthBackend()
        let model = makeModel(backend)

        await model.addPasskey { _ in throw ASAuthorizationError(.canceled) }

        #expect(model.errorMessage == nil)
        #expect(!model.addedPasskey)
        #expect(backend.registeredPasskeys.isEmpty)
    }

    @Test func aDeviceThatAlreadyHasAPasskeySaysSo() async {
        let model = makeModel(FakeAuthBackend())

        await model.addPasskey { _ in throw ASAuthorizationError(.matchedExcludedCredential) }

        #expect(model.errorMessage == "This device already has a passkey for TV Box.")
    }

    @Test func aPasskeyIOSCannotMakeSaysSoInPlainWords() async {
        let model = makeModel(FakeAuthBackend())

        await model.addPasskey { _ in throw ASAuthorizationError(.failed) }

        #expect(model.errorMessage == "Couldn't add a passkey right now. Try again later.")
    }

    @Test func aServerFailureSaysWhyAndCanBeDismissed() async {
        let backend = FakeAuthBackend()
        backend.settingsError = BackendError.server("nope")
        let model = makeModel(backend)

        await model.addPasskey { _ in registration }

        #expect(model.errorMessage == "nope")
        model.dismissError()
        #expect(model.errorMessage == nil)
    }

    @Test func deletingTheAccountSignsOutOnlyOnceTheServerHasDeletedIt() async {
        let backend = FakeAuthBackend()
        let deleted = DeletionLog()
        let model = makeModel(backend, deleted: deleted)

        await model.deleteAccount()

        #expect(backend.deleteAccountCalls == 1)
        #expect(deleted.count == 1)
        #expect(!model.isDeleting)
        #expect(model.errorMessage == nil)
    }

    @Test func aFailedDeleteKeepsYouSignedInAndSaysWhy() async {
        let backend = FakeAuthBackend()
        backend.settingsError = BackendError.server("Couldn't delete your account. Try again.")
        let deleted = DeletionLog()
        let model = makeModel(backend, deleted: deleted)

        await model.deleteAccount()

        #expect(deleted.count < 1)
        #expect(model.errorMessage == "Couldn't delete your account. Try again.")
    }

    @Test func theAuthModelsSettingsSignOutAfterADelete() async {
        let backend = FakeAuthBackend()
        backend.resolution = .account(.sample())
        let auth = AuthModel(backend: backend)
        await auth.resolveAccount()

        await auth.makeAccountSettingsModel().deleteAccount()

        #expect(auth.phase == .signedOut)
        #expect(backend.signOutCalls == 1)
    }
}

@MainActor
private final class DeletionLog {
    var count = 0
}
