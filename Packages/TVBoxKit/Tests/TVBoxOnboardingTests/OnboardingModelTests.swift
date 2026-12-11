import Foundation
import Supabase
import Testing
import TVBoxCore
@testable import TVBoxOnboarding
import TVBoxTestSupport

@MainActor
struct OnboardingModelTests {
    private nonisolated final class FinishCounter {
        var calls = 0
    }

    private func makeModel(
        user: AppUser = .sample(firstName: nil, lastName: nil, profileCompletedAt: nil),
        missing: [OnboardingStep] = [.name, .birthday],
        backend: FakeProfileBackend = FakeProfileBackend(),
        finished: FinishCounter = FinishCounter()
    ) -> OnboardingModel {
        OnboardingModel(user: user, missingSteps: missing, backend: backend) { finished.calls += 1 }
    }

    @Test func savedNamesAreCutOffAtTheLimit() async {
        let backend = FakeProfileBackend()
        let model = makeModel(backend: backend)
        model.firstName = String(repeating: "a", count: 80)
        model.lastName = String(repeating: "b", count: 80)
        await model.advance()

        let expected = String(repeating: "a", count: OnboardingConstants.maxNameLength)
            + " " + String(repeating: "b", count: OnboardingConstants.maxNameLength)
        #expect(backend.savedNames == [expected])
    }

    @Test func aSavedDisplayNameIsCutOffAtTheLimit() async {
        let backend = FakeProfileBackend()
        let model = makeModel(missing: [.displayName], backend: backend)
        model.displayName = String(repeating: "c", count: 80)
        await model.advance()

        #expect(backend.savedDisplayNames == [String(repeating: "c", count: OnboardingConstants.maxDisplayNameLength)])
    }

    @Test func aCutThatLandsOnASpaceLeavesNoTrailingSpace() async {
        let backend = FakeProfileBackend()
        let model = makeModel(missing: [.displayName], backend: backend)
        let stem = String(repeating: "d", count: OnboardingConstants.maxDisplayNameLength - 1)
        model.displayName = stem + " tail"
        await model.advance()

        #expect(backend.savedDisplayNames == [stem])
    }

    @Test func stepsAreMissingRequiredThenOptional() {
        let model = makeModel()
        #expect(model.steps == [.name, .birthday, .displayName])
    }

    @Test func namesArePrefilledFromTheUser() {
        let model = makeModel(user: .sample(firstName: "Tarun", lastName: "Ravipati", profileCompletedAt: nil), missing: [.birthday])
        #expect(model.firstName == "Tarun")
        #expect(model.lastName == "Ravipati")
    }

    @Test func continueIsDisabledUntilBothNamesAreFilled() {
        let model = makeModel()
        #expect(!model.canContinue)
        model.firstName = "Tarun"
        #expect(!model.canContinue)
        model.lastName = "   "
        #expect(!model.canContinue, "whitespace-only must not count")
        model.lastName = "Ravipati"
        #expect(model.canContinue)
    }

    @Test func advancingTheNameStepSavesTrimmedNamesAndMovesOn() async {
        let backend = FakeProfileBackend()
        let model = makeModel(backend: backend)
        model.firstName = "  Tarun "
        model.lastName = "Ravipati"

        await model.advance()

        #expect(backend.savedNames == ["Tarun Ravipati"])
        #expect(model.currentStep == .birthday)
    }

    @Test func underageBirthdayIsBlockedAndNotSaved() async {
        let backend = FakeProfileBackend()
        let model = makeModel(missing: [.birthday], backend: backend)
        model.pickBirthday(Calendar.current.date(byAdding: .year, value: -17, to: .now) ?? .now)

        await model.advance()

        #expect(backend.savedBirthdays.isEmpty)
        #expect(model.currentStep == .birthday)
        #expect(model.errorMessage == OnboardingError.underMinimumAge.errorDescription)
    }

    @Test func adultBirthdayIsSavedAndMovesOn() async {
        let backend = FakeProfileBackend()
        let model = makeModel(missing: [.birthday], backend: backend)
        model.pickBirthday(Calendar.current.date(byAdding: .year, value: -30, to: .now) ?? .now)

        await model.advance()

        #expect(backend.savedBirthdays.count == 1)
        #expect(model.currentStep == .displayName)
    }

    @Test func blankDisplayNameIsSavedAsNil() async {
        let backend = FakeProfileBackend()
        let model = makeModel(missing: [], backend: backend)
        model.displayName = "   "

        await model.advance()

        #expect(backend.savedDisplayNames == [nil])
    }

    @Test func finishingTheLastStepCompletesTheProfileOnce() async {
        let backend = FakeProfileBackend()
        let finished = FinishCounter()
        let user = AppUser.sample(profileCompletedAt: nil)
        let model = makeModel(user: user, missing: [], backend: backend, finished: finished)
        model.displayName = "TK"

        await model.advance()

        #expect(backend.savedDisplayNames == ["TK"])
        #expect(backend.completedUserIDs == [user.id])
        #expect(finished.calls == 1)
    }

    @Test func skippingARequiredStepDoesNothing() async {
        let backend = FakeProfileBackend()
        let model = makeModel(backend: backend)

        await model.skip()

        #expect(model.currentStep == .name)
        #expect(backend.completedUserIDs.isEmpty)
    }

    @Test func skippingTheLastOptionalStepStillCompletesTheProfile() async {
        let backend = FakeProfileBackend()
        let finished = FinishCounter()
        let model = makeModel(user: .sample(profileCompletedAt: nil), missing: [], backend: backend, finished: finished)

        await model.skip()

        #expect(backend.savedDisplayNames.isEmpty, "skip must not save anything")
        #expect(backend.completedUserIDs.count == 1)
        #expect(finished.calls == 1)
    }

    @Test func saveFailureKeepsTheStepAndShowsTheError() async {
        let backend = FakeProfileBackend()
        backend.failure = TestError()
        let finished = FinishCounter()
        let model = makeModel(backend: backend, finished: finished)
        model.firstName = "Tarun"
        model.lastName = "Ravipati"

        await model.advance()

        #expect(model.currentStep == .name)
        #expect(model.errorMessage?.contains("Couldn't save your profile") == true)
        #expect(finished.calls == 0)
        #expect(!model.isSaving)

        backend.failure = URLError(.notConnectedToInternet)
        await model.advance()
        #expect(model.errorMessage?.contains("offline") == true)
        backend.failure = PostgrestError(code: "23514", message: SupabaseSchema.objectionableText)
        await model.advance()
        #expect(model.errorMessage == "That name isn't allowed. Try another.")
        backend.failure = BackendError.server("Saving your profile isn't set up yet.")
        await model.advance()
        #expect(model.errorMessage == "Saving your profile isn't set up yet.")
    }

    @Test func goBackReturnsToThePreviousStepAndClearsTheError() async {
        let model = makeModel()
        model.firstName = "Tarun"
        model.lastName = "Ravipati"
        await model.advance()
        #expect(model.currentStep == .birthday)

        model.goBack()

        #expect(model.currentStep == .name)
        #expect(model.errorMessage == nil)
        #expect(!model.canGoBack)
    }

    @Test func controlsAreLockedWhileASaveIsInFlight() async {
        let backend = FakeProfileBackend()
        let gate = AsyncGate()
        backend.gate = gate
        let model = makeModel(backend: backend)
        model.firstName = "Ada"
        model.lastName = "Lovelace"

        let save = Task { await model.advance() }
        await Task.yield()

        #expect(model.isSaving)
        #expect(!model.canContinue)
        #expect(!model.canGoBack)

        await gate.open()
        await save.value
        #expect(!model.isSaving)
    }

    @Test func goingBackFromTheFirstStepDoesNothing() {
        let model = makeModel()
        model.goBack()
        #expect(model.stepIndex == 0)
    }

    @Test func theBirthdayStepBlocksUntilADateIsPicked() async {
        let model = makeModel(missing: [.birthday])
        #expect(!model.hasPickedBirthday)
        #expect(!model.canContinue)

        model.pickBirthday(Calendar.current.date(byAdding: .year, value: -30, to: .now) ?? .now)

        #expect(model.hasPickedBirthday)
        #expect(model.canContinue)
    }

    @Test func theDisplayNameStepCanAlwaysContinue() async {
        let model = makeModel(missing: [])
        #expect(model.currentStep == .displayName)
        #expect(model.canContinue)
    }
}
