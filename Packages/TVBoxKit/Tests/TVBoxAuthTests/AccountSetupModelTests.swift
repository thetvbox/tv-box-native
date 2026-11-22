import Foundation
import Testing
@testable import TVBoxAuth
import TVBoxCore
import TVBoxTestSupport

@MainActor
struct AccountSetupModelTests {
    private nonisolated final class CompletionCounter {
        var calls = 0
    }

    private func makeModel(
        backend: FakeAuthBackend = FakeAuthBackend(),
        counter: CompletionCounter = CompletionCounter(),
        debounce: Duration = .zero
    ) -> AccountSetupModel {
        AccountSetupModel(backend: backend, debounce: debounce) { counter.calls += 1 }
    }

    @Test func emptyUsernameIsIdle() async {
        let model = makeModel()
        await model.checkAvailability()
        #expect(model.availability == .idle)
    }

    @Test func invalidUsernameNeverHitsTheBackend() async {
        let backend = FakeAuthBackend()
        let model = makeModel(backend: backend)
        model.username = "a!"
        await model.checkAvailability()
        #expect(model.availability == .invalid)
        #expect(backend.checkedUsernames.isEmpty)
    }

    @Test func freeUsernameIsAvailable() async {
        let backend = FakeAuthBackend()
        let model = makeModel(backend: backend)
        model.username = "tarun_1"
        await model.checkAvailability()
        #expect(model.availability == .available)
        #expect(backend.checkedUsernames == ["tarun_1"])
    }

    @Test func takenUsernameIsReported() async {
        let backend = FakeAuthBackend()
        backend.usernameIsAvailable = false
        let model = makeModel(backend: backend)
        model.username = "tarun"
        await model.checkAvailability()
        #expect(model.availability == .taken)
    }

    @Test func availabilityLookupFailureSurfacesErrorAndResetsState() async {
        let backend = FakeAuthBackend()
        backend.availabilityError = TestError()
        let model = makeModel(backend: backend)
        model.username = "tarun"
        await model.checkAvailability()
        #expect(model.availability == .idle)
        #expect(model.errorMessage == "boom")
    }

    @Test func createAccountSucceedsOnlyWhenAvailable() async {
        let backend = FakeAuthBackend()
        let counter = CompletionCounter()
        let model = makeModel(backend: backend, counter: counter)

        model.username = "tarun"
        model.inviteCode = " invite "
        await model.createAccount()
        #expect(backend.createdUsernames.isEmpty, "createAccount must not run before availability is confirmed")

        await model.checkAvailability()
        await model.createAccount()
        #expect(backend.createdUsernames == ["tarun"])
        #expect(backend.redeemedInviteCodes == ["invite"])
        #expect(counter.calls == 1)
    }

    @Test func anAccountNeedsAnInviteCode() async {
        let backend = FakeAuthBackend()
        let model = makeModel(backend: backend)
        model.username = "tarun"
        await model.checkAvailability()
        model.inviteCode = "   "

        #expect(!model.canCreate)
        await model.createAccount()
        #expect(backend.createdUsernames.isEmpty)
    }

    @Test func aWrongInviteCodeShowsWhy() async {
        let backend = FakeAuthBackend()
        backend.createAccountError = AuthBackendError.invalidInvite
        let counter = CompletionCounter()
        let model = makeModel(backend: backend, counter: counter)
        model.username = "tarun"
        model.inviteCode = "nope"
        await model.checkAvailability()

        await model.createAccount()

        #expect(model.errorMessage == AuthBackendError.invalidInvite.errorDescription)
        #expect(counter.calls == 0)
    }

    @Test func usernameTakenRaceMarksTakenAndDoesNotComplete() async {
        let backend = FakeAuthBackend()
        backend.createAccountError = AuthBackendError.usernameTaken
        let counter = CompletionCounter()
        let model = makeModel(backend: backend, counter: counter)
        model.username = "tarun"
        model.inviteCode = "invite"
        await model.checkAvailability()

        await model.createAccount()

        #expect(model.availability == .taken)
        #expect(counter.calls == 0)
    }

    @Test func otherCreateFailureSurfacesError() async {
        let backend = FakeAuthBackend()
        backend.createAccountError = AuthBackendError.emailAlreadyRegistered
        let counter = CompletionCounter()
        let model = makeModel(backend: backend, counter: counter)
        model.username = "tarun"
        model.inviteCode = "invite"
        await model.checkAvailability()

        await model.createAccount()

        #expect(model.errorMessage == AuthBackendError.emailAlreadyRegistered.errorDescription)
        #expect(counter.calls == 0)
        model.dismissError()
        #expect(model.errorMessage == nil)
    }

    @Test func linkFlowSendsCodeThenLinksAndCompletes() async {
        let backend = FakeAuthBackend()
        let counter = CompletionCounter()
        let model = makeModel(backend: backend, counter: counter)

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
        let model = makeModel(backend: backend, counter: counter)

        let sent = await model.sendLinkCode(email: "old@example.com")
        await model.linkAccount(email: "old@example.com", code: "123456")

        #expect(!sent)
        #expect(model.errorMessage == "This sign-in is already linked to a different account.")
        #expect(counter.calls == 0)
    }

    @Test func aCancelledCheckStaysPending() async {
        let backend = FakeAuthBackend()
        let model = makeModel(backend: backend, debounce: .seconds(60))
        model.username = "valid_name"

        let check = Task { await model.checkAvailability() }
        await Task.yield()
        check.cancel()
        await check.value

        #expect(model.availability == .checking)
        #expect(backend.checkedUsernames.isEmpty)
    }

    @Test func aNetworkCancellationFromASupersededCheckShowsNoError() async {
        let backend = FakeAuthBackend()
        let gate = AsyncGate()
        backend.availabilityGate = gate
        backend.availabilityError = URLError(.cancelled)
        let model = makeModel(backend: backend)
        model.username = "valid_name"

        let check = Task { await model.checkAvailability() }
        while backend.checkedUsernames.isEmpty { await Task.yield() }
        check.cancel()
        await gate.open()
        await check.value

        #expect(model.errorMessage == nil)
        #expect(model.availability == .checking)
    }
}
