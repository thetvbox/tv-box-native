import Foundation
import Testing
import TVBoxAuth
import TVBoxCore
import TVBoxTestSupport

@MainActor
struct AccountSettingsModelTests {
    private func makeModel(_ backend: FakeAuthBackend, deleted: DeletionLog = DeletionLog()) -> AccountSettingsModel {
        AccountSettingsModel(backend: backend) { deleted.count += 1 }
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
        model.dismissError()
        #expect(model.errorMessage == nil)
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
