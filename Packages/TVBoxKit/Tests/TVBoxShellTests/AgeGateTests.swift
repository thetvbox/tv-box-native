import Foundation
import Testing
import TVBoxShell

@MainActor
struct AgeGateTests {
    private func freshDefaults() -> UserDefaults {
        let suite = "AgeGateTests.\(UUID().uuidString)"
        return UserDefaults(suiteName: suite) ?? .standard
    }

    @Test func whereNoCheckIsRequiredEveryoneIsLetIn() async {
        let gate = AgeGate(defaults: freshDefaults())

        await gate.verify(isRequired: { false }, declaredAge: { .minor })

        #expect(gate.state == .allowed)
    }

    @Test func whenAppleCannotSayWhetherACheckIsRequiredTheBirthdayStands() async {
        let gate = AgeGate(defaults: freshDefaults())

        await gate.verify(isRequired: { throw URLError(.timedOut) }, declaredAge: { .minor })

        #expect(gate.state == .allowed)
    }

    @Test func anAdultIsLetInAndNotAskedAgainOnThisDevice() async {
        let defaults = freshDefaults()
        let gate = AgeGate(defaults: defaults)
        await gate.verify(isRequired: { true }, declaredAge: { .adult })
        #expect(gate.state == .allowed)

        let later = AgeGate(defaults: defaults)
        await later.verify(isRequired: { true }, declaredAge: { .minor })
        #expect(later.state == .allowed)
    }

    @Test func aMinorOrSomeoneWhoWontShareIsKeptOut() async {
        let minor = AgeGate(defaults: freshDefaults())
        await minor.verify(isRequired: { true }, declaredAge: { .minor })
        #expect(minor.state == .underage)

        let declined = AgeGate(defaults: freshDefaults())
        await declined.verify(isRequired: { true }, declaredAge: { .declined })
        #expect(declined.state == .underage)
    }

    @Test func onceLetInLaterChecksAskAppleNothing() async {
        let gate = AgeGate(defaults: freshDefaults())
        await gate.verify(isRequired: { false }, declaredAge: { .minor })
        var asked = false

        await gate.verify(isRequired: { asked = true; return true }, declaredAge: { .minor })

        #expect(gate.state == .allowed)
        #expect(!asked)
    }

    @Test func aRememberedAdultStartsInWithoutWaiting() async {
        let defaults = freshDefaults()
        await AgeGate(defaults: defaults).verify(isRequired: { true }, declaredAge: { .adult })

        #expect(AgeGate(defaults: defaults).state == .allowed)
    }

    @Test func aCheckThatFailsCanBeTriedAgain() async {
        let gate = AgeGate(defaults: freshDefaults())

        await gate.verify(isRequired: { true }, declaredAge: { throw URLError(.timedOut) })
        #expect(gate.state == .failed)

        await gate.verify(isRequired: { true }, declaredAge: { .adult })
        #expect(gate.state == .allowed)
    }
}
