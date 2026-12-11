import Foundation
import Testing
@testable import TVBoxAuth
import TVBoxCore
import TVBoxOnboarding
import TVBoxTestSupport

@MainActor
struct AccountSetupModelTests {
    private nonisolated final class CompletionCounter {
        var calls = 0
    }

    private static let now = Date(timeIntervalSince1970: 1_800_000_000)
    private static let secondsPerYear: TimeInterval = 31_557_600
    private static let adultAge: TimeInterval = 30
    private static let childAge: TimeInterval = 12

    private func makeModel(
        backend: FakeAuthBackend = FakeAuthBackend(),
        counter: CompletionCounter = CompletionCounter(),
        debounce: Duration = .zero
    ) -> AccountSetupModel {
        AccountSetupModel(backend: backend, debounce: debounce, now: Self.now) { counter.calls += 1 }
    }

    /// A model with every answer given and the username checked, ready to create.
    private func readyModel(
        backend: FakeAuthBackend,
        counter: CompletionCounter = CompletionCounter(),
        age: TimeInterval = adultAge
    ) async -> AccountSetupModel {
        let model = makeModel(backend: backend, counter: counter)
        model.username = "jordan"
        model.firstName = " Jordan "
        model.lastName = "Lee"
        model.pickBirthday(Date.now.addingTimeInterval(-age * Self.secondsPerYear))
        await model.checkAvailability()
        return model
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
        model.username = "jordan_1"
        await model.checkAvailability()
        #expect(model.availability == .available)
        #expect(backend.checkedUsernames == ["jordan_1"])
    }

    @Test func takenUsernameIsReported() async {
        let backend = FakeAuthBackend()
        backend.usernameIsAvailable = false
        let model = makeModel(backend: backend)
        model.username = "jordan"
        await model.checkAvailability()
        #expect(model.availability == .taken)
    }

    @Test func availabilityLookupFailureSurfacesErrorAndResetsState() async {
        let backend = FakeAuthBackend()
        backend.availabilityError = TestError()
        let model = makeModel(backend: backend)
        model.username = "jordan"
        await model.checkAvailability()
        #expect(model.availability == .idle)
        #expect(model.errorMessage == "boom")
    }

    @Test func createAccountWaitsForEveryRequiredAnswer() async {
        let backend = FakeAuthBackend()
        let model = makeModel(backend: backend)
        model.username = "jordan"
        await model.checkAvailability()
        model.firstName = "Jordan"
        model.lastName = "  "
        #expect(!model.canCreate, "a last name is still needed")
        model.lastName = "Lee"
        #expect(model.canCreate)

        await model.createAccount()

        #expect(backend.createdAccounts.isEmpty, "a birthday is still needed")
        #expect(model.errorMessage != nil)
        model.pickBirthday(Self.now.addingTimeInterval(-Self.adultAge * Self.secondsPerYear))
        await model.createAccount()
        #expect(backend.createdAccounts.count == 1)
    }

    @Test func createAccountSendsTheTrimmedAnswersAndCompletes() async {
        let backend = FakeAuthBackend()
        let counter = CompletionCounter()
        let model = await readyModel(backend: backend, counter: counter)
        model.displayName = "  "

        await model.createAccount()

        #expect(backend.createdAccounts.map(\.username) == ["jordan"])
        #expect(backend.createdAccounts.first?.firstName == "Jordan")
        #expect(backend.createdAccounts.first?.displayName == nil)
        #expect(counter.calls == 1)
    }

    @Test func aDisplayNameIsKept() async {
        let backend = FakeAuthBackend()
        let model = await readyModel(backend: backend)
        model.displayName = " T "

        await model.createAccount()

        #expect(backend.createdAccounts.first?.displayName == "T")
    }

    @Test func someoneUnderTheMinimumAgeIsTurnedAwayBeforeAnythingIsCreated() async {
        let backend = FakeAuthBackend()
        let counter = CompletionCounter()
        let model = await readyModel(backend: backend, counter: counter, age: Self.childAge)

        await model.createAccount()

        #expect(backend.createdAccounts.isEmpty)
        #expect(model.errorMessage == OnboardingError.underMinimumAge.errorDescription)
        #expect(counter.calls == 0)
    }

    @Test func theSignInFillsInANameAppleShared() async {
        let backend = FakeAuthBackend()
        backend.login = SignedInLogin(email: nil, firstName: "Ada", lastName: "Lovelace")
        let model = makeModel(backend: backend)
        model.lastName = "Byron"

        await model.loadLogin()

        #expect(model.login?.email == nil)
        #expect(model.firstName == "Ada")
        #expect(model.lastName == "Byron", "a name already typed stays")
    }

    @Test func anEmailSignInLeavesTheNameToBeTyped() async {
        let backend = FakeAuthBackend()
        backend.login = SignedInLogin(email: "nia@example.com")
        let model = makeModel(backend: backend)

        await model.loadLogin()

        #expect(model.login?.email == "nia@example.com")
        #expect(model.firstName.isEmpty)
        #expect(model.lastName.isEmpty)
    }

    @Test func usernameTakenRaceMarksTakenAndDoesNotComplete() async {
        let backend = FakeAuthBackend()
        backend.createAccountError = AuthBackendError.usernameTaken
        let counter = CompletionCounter()
        let model = await readyModel(backend: backend, counter: counter)

        await model.createAccount()

        #expect(model.availability == .taken)
        #expect(counter.calls == 0)
    }

    @Test func otherCreateFailureSurfacesError() async {
        let backend = FakeAuthBackend()
        backend.createAccountError = AuthBackendError.emailAlreadyRegistered
        let counter = CompletionCounter()
        let model = await readyModel(backend: backend, counter: counter)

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
