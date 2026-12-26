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
        AccountSetupModel(backend: backend, debounce: debounce, now: Self.now, digit: { 7 }, onCompleted: { counter.calls += 1 })
    }

    /// A model with every answer given and the username checked, ready to create.
    private func readyModel(
        backend: FakeAuthBackend,
        counter: CompletionCounter = CompletionCounter(),
        age: TimeInterval = adultAge
    ) async -> AccountSetupModel {
        let model = makeModel(backend: backend, counter: counter)
        model.username = "jordan"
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
        backend.takenUsernames = ["jordan", "jordan77"]
        let model = makeModel(backend: backend)
        model.username = "jordan"
        await model.checkAvailability()
        #expect(model.availability == .taken)
        #expect(model.alternative == "jordan777", "the first free one like it is offered")

        await model.createAccount()
        #expect(model.errorMessage == AuthBackendError.usernameTaken.errorDescription)
        model.takeAlternative()
        await model.checkAvailability()
        #expect(model.username == "jordan777")
        #expect(model.availability == .available)
        #expect(model.alternative == nil)
        #expect(model.errorMessage == nil)
        #expect(backend.checkedUsernames == ["jordan", "jordan77", "jordan777"], "a username known to be free isn't checked again")
    }

    @Test func takingAnAlternativeWithoutOneChangesNothing() {
        let model = makeModel()
        model.takeAlternative()
        #expect(model.username.isEmpty)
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

    @Test func createSaysWhatIsStillNeededFromTheTopOfThePageDown() async {
        let backend = FakeAuthBackend()
        let model = makeModel(backend: backend)

        await model.createAccount()
        #expect(model.errorMessage == AuthBackendError.invalidUsername.errorDescription)

        model.username = "jordan"
        await model.checkAvailability()
        await model.createAccount()
        #expect(model.errorMessage == OnboardingError.birthdayNotPicked.errorDescription)
        #expect(backend.createdAccounts.isEmpty)

        model.pickBirthday(Self.now.addingTimeInterval(-Self.adultAge * Self.secondsPerYear))
        #expect(model.errorMessage == nil, "answering clears the question")
        await model.createAccount()
        #expect(backend.createdAccounts.count == 1)
    }

    @Test func theAccountTakesTheNameTheSignInShared() async {
        let backend = FakeAuthBackend()
        backend.login = SignedInLogin(email: nil, firstName: " Ada ", lastName: "Lovelace")
        let counter = CompletionCounter()
        let model = await readyModel(backend: backend, counter: counter)
        await model.loadLogin()

        await model.createAccount()

        #expect(backend.createdAccounts.map(\.username) == ["jordan"], "a username already typed stays")
        #expect(backend.createdAccounts.first?.names == ProfileNames(first: "Ada", last: "Lovelace"))
        #expect(counter.calls == 1)
    }

    @Test func aNameTheDatabaseRefusesIsLeftOutRatherThanBlockingTheAccount() async {
        let backend = FakeAuthBackend()
        backend.login = SignedInLogin(email: nil, firstName: "Ada", lastName: "Coon")
        backend.refusesNames = true
        let model = await readyModel(backend: backend)
        await model.loadLogin()

        await model.createAccount()

        #expect(backend.createdAccounts.map(\.names) == [.none])
        #expect(model.errorMessage == nil)
    }

    @Test func aSecondTapWhileCreatingDoesNothing() async {
        let backend = FakeAuthBackend()
        let gate = AsyncGate()
        let model = await readyModel(backend: backend)
        backend.createGate = gate

        let create = Task { await model.createAccount() }
        await gate.arrival()
        #expect(model.isBusy)
        await model.createAccount()
        await gate.open()
        await create.value

        #expect(backend.createdAccounts.count == 1)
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

    @Test func aFreeUsernameIsFilledInFromTheNameAppleShared() async {
        let backend = FakeAuthBackend()
        backend.login = SignedInLogin(email: nil, firstName: "Ada", lastName: "Lovelace")
        backend.takenUsernames = ["ada"]
        let model = makeModel(backend: backend)

        await model.loadLogin()
        await model.checkAvailability()

        #expect(model.username == "ada77")
        #expect(model.availability == .available)
        #expect(model.sharedName.full == "Ada Lovelace")
        #expect(backend.checkedUsernames == ["ada", "ada77"])
    }

    @Test func aUsernameTypedWhileOneIsBeingFoundStays() async {
        let backend = FakeAuthBackend()
        backend.login = SignedInLogin(email: nil, firstName: "Ada")
        let gate = AsyncGate()
        backend.availabilityGate = gate
        let model = makeModel(backend: backend)

        let loading = Task { await model.loadLogin() }
        await gate.arrival()
        model.username = "countess"
        await gate.open()
        await loading.value

        #expect(model.username == "countess")
    }

    @Test func nothingIsFilledInWhenEveryIdeaIsTakenOrNoneCanBeChecked() async {
        let backend = FakeAuthBackend()
        backend.login = SignedInLogin(email: nil, firstName: "Ada")
        backend.takenUsernames = ["ada", "ada77", "ada777", "ada7777"]
        let full = makeModel(backend: backend)
        await full.loadLogin()
        #expect(full.username.isEmpty)

        backend.availabilityError = TestError()
        let offline = makeModel(backend: backend)
        await offline.loadLogin()
        #expect(offline.username.isEmpty)
        #expect(offline.errorMessage == nil)
    }

    @Test func anEmailSignInLeavesTheUsernameToBeTyped() async {
        let backend = FakeAuthBackend()
        backend.login = SignedInLogin(email: "nia@example.com")
        let model = makeModel(backend: backend)

        await model.loadLogin()

        #expect(model.login?.email == "nia@example.com")
        #expect(model.username.isEmpty)
        #expect(model.sharedName == .none)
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
        await gate.arrival()
        check.cancel()
        await gate.open()
        await check.value

        #expect(model.errorMessage == nil)
        #expect(model.availability == .checking)
    }
}
