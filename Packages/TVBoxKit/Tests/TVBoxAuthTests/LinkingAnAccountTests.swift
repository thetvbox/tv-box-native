import Testing
@testable import TVBoxAuth
import TVBoxCore
import TVBoxTestSupport

/// Connecting a new sign-in to an account made another way.
@MainActor
struct LinkingAnAccountTests {
    private nonisolated final class CompletionCounter {
        var calls = 0
    }

    @Test func linkingTheEmailAlreadySignedInWithIsExplainedBeforeAnyCodeIsSent() async {
        let backend = FakeAuthBackend()
        backend.login = SignedInLogin(email: "nia@example.com")
        let model = AccountSetupModel(backend: backend) {}
        await model.loadLogin()

        #expect(await !model.sendLinkCode(email: "nia@example.com"))
        #expect(backend.sentLinkCodes.isEmpty)
        #expect(model.errorMessage == AuthBackendError.alreadySignedInWithEmail.errorDescription)
    }

    @Test func linkFlowSendsCodeThenLinksAndCompletes() async {
        let backend = FakeAuthBackend()
        let counter = CompletionCounter()
        let model = AccountSetupModel(backend: backend) { counter.calls += 1 }

        let sent = await model.sendLinkCode(email: "old@example.com")
        await model.linkAccount(email: "old@example.com", code: "123456")

        #expect(sent)
        #expect(backend.sentLinkCodes == ["old@example.com"])
        #expect(backend.linkedAccounts == ["old@example.com:123456"])
        #expect(counter.calls == 1)
    }

    @Test func linkFailureSurfacesErrorAndDoesNotComplete() async {
        let backend = FakeAuthBackend()
        backend.linkError = BackendError.server("This sign-in is already linked to a different account.")
        let counter = CompletionCounter()
        let model = AccountSetupModel(backend: backend) { counter.calls += 1 }

        let sent = await model.sendLinkCode(email: "old@example.com")
        await model.linkAccount(email: "old@example.com", code: "123456")

        #expect(!sent)
        #expect(model.errorMessage == "This sign-in is already linked to a different account.")
        #expect(counter.calls == 0)
    }
}
