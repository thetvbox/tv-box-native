import Foundation
import Testing
import TVBoxCore
@testable import TVBoxOnboarding
import TVBoxTestSupport

@MainActor
struct OnboardingModelTests {
    private nonisolated final class FinishCounter {
        var calls = 0
    }

    private let user = AppUser.sample(profileCompletedAt: nil)

    private func makeModel(backend: FakeProfileBackend, finished: FinishCounter = FinishCounter()) -> OnboardingModel {
        OnboardingModel(user: user, backend: backend) { finished.calls += 1 }
    }

    private func years(ago count: Int) -> Date {
        Calendar.current.date(byAdding: .year, value: -count, to: .now) ?? .now
    }

    @Test func aBirthdayNotPickedIsAskedForRatherThanTakenFromTheWheel() async {
        let backend = FakeProfileBackend()
        let model = makeModel(backend: backend)

        await model.finish()

        #expect(backend.savedBirthdays.isEmpty)
        #expect(model.errorMessage == OnboardingError.birthdayNotPicked.errorDescription)
        model.pickBirthday(years(ago: 30))
        #expect(model.errorMessage == nil, "answering clears the question")
    }

    @Test func someoneTooYoungIsTurnedAwayAndNothingIsSaved() async {
        let backend = FakeProfileBackend()
        let model = makeModel(backend: backend)
        model.pickBirthday(years(ago: 17))

        await model.finish()

        #expect(backend.savedBirthdays.isEmpty)
        #expect(model.errorMessage == OnboardingError.underMinimumAge.errorDescription)
    }

    @Test func anAdultsBirthdayIsSavedAndCompletesTheProfile() async {
        let backend = FakeProfileBackend()
        let finished = FinishCounter()
        let model = makeModel(backend: backend, finished: finished)
        model.pickBirthday(years(ago: 30))

        await model.finish()

        #expect(backend.savedBirthdays == [model.birthday])
        #expect(backend.completedUserIDs == [user.id])
        #expect(finished.calls == 1)
    }

    @Test func aFailedSaveSaysSoAndCanBeTriedAgain() async {
        let backend = FakeProfileBackend()
        backend.failure = TestError()
        let finished = FinishCounter()
        let model = makeModel(backend: backend, finished: finished)
        model.pickBirthday(years(ago: 30))

        await model.finish()
        #expect(model.errorMessage?.contains("Couldn't save your profile") == true)
        #expect(finished.calls == 0)

        backend.failure = nil
        await model.finish()
        #expect(model.errorMessage == nil)
        #expect(finished.calls == 1)
    }

    @Test func aSecondTapWhileSavingDoesNothing() async {
        let backend = FakeProfileBackend()
        let gate = AsyncGate()
        backend.gate = gate
        let model = makeModel(backend: backend)
        model.pickBirthday(years(ago: 30))

        let save = Task { await model.finish() }
        await gate.arrival()
        #expect(model.isSaving)
        await model.finish()
        await gate.open()
        await save.value

        #expect(backend.savedBirthdays.count == 1)
        #expect(!model.isSaving)
    }
}
