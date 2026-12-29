import AuthenticationServices
import Foundation
import Testing
@testable import TVBoxAuth
import TVBoxCore
import TVBoxTestSupport

@MainActor
struct PasskeysModelTests {
    private final class StillWorking {
        var told: [[Data]] = []
    }

    private let backend = FakeAuthBackend()
    private let registration = PasskeyRegistration(credentialID: Data([1]), clientDataJSON: Data([2]), attestationObject: Data([3]))
    private let first = Passkey(id: UUID(), credentialID: "AQID", createdAt: .distantPast)
    private let second = Passkey(id: UUID(), credentialID: "BAU", createdAt: .now)

    private func makeModel(told: StillWorking = StillWorking()) -> PasskeysModel {
        AuthModel(backend: backend).makePasskeysModel { told.told.append($0) }
    }

    @Test func thePageKnowsWhetherThereIsAPasskeyOnceItHasLooked() async {
        let model = makeModel()
        #expect(model.isOn == nil)
        await model.load()
        #expect(model.isOn == false)

        backend.passkeys = [first]
        backend.logins = [LinkedLogin(provider: .email, email: "ada@example.com")]
        await model.load()
        #expect(model.isOn == true)
        #expect(model.passkeys == [first])
        #expect(model.logins.map(\.email) == ["ada@example.com"])
    }

    @Test func aFailedLookSaysWhyAndALaterOneKeepsWhatWasThere() async {
        backend.settingsError = BackendError.server("nope")
        let model = makeModel()
        await model.load()
        #expect(model.loadError == "nope")
        #expect(model.isOn == nil)

        backend.settingsError = nil
        backend.passkeys = [first]
        await model.load()
        #expect(model.loadError == nil)
        backend.settingsError = BackendError.server("nope")
        await model.load()
        #expect(model.passkeys == [first])
        #expect(model.loadError == nil)
    }

    @Test func addingAPasskeyRegistersWhatIOSMadeForTheServersChallenge() async {
        let model = makeModel()
        var askedFor: PasskeyRegistrationChallenge?

        await model.add { challenge in
            askedFor = challenge
            backend.passkeys = [first]
            return registration
        }

        #expect(askedFor == backend.registrationChallenge)
        #expect(backend.registeredPasskeys == [registration])
        #expect(model.addedCount == 1)
        #expect(model.passkeys == [first], "the new one is in the list at once")
        #expect(!model.isAdding)
    }

    @Test func aSecondTapWhileOneIsBeingAddedDoesNothing() async {
        let gate = AsyncGate()
        let model = makeModel()
        let adding = Task {
            await model.add { _ in
                await gate.wait()
                return registration
            }
        }
        await gate.arrival()
        #expect(model.isAdding)
        await model.add { _ in registration }
        await gate.open()
        await adding.value
        #expect(backend.registeredPasskeys.count == 1)
    }

    @Test func cancellingTheSystemSheetSaysNothing() async {
        let model = makeModel()
        await model.add { _ in throw ASAuthorizationError(.canceled) }
        #expect(model.errorMessage == nil)
        #expect(model.addedCount == 0)
        #expect(backend.registeredPasskeys.isEmpty)
    }

    @Test func aPasskeyThatCannotBeMadeSaysSoInPlainWords() async {
        let model = makeModel()
        await model.add { _ in throw ASAuthorizationError(.matchedExcludedCredential) }
        #expect(model.errorMessage == "You already have a passkey on this device, so you're all set.")
        await model.add { _ in throw ASAuthorizationError(.failed) }
        #expect(model.errorMessage == "Couldn't add a passkey right now. Try again later.")
        backend.settingsError = BackendError.server("nope")
        await model.add { _ in registration }
        #expect(model.errorMessage == "nope")
        model.dismissError()
        #expect(model.errorMessage == nil)
    }

    @Test func takingAPasskeyAwayTellsThePasswordAppWhichStillWork() async {
        backend.passkeys = [first, second]
        let told = StillWorking()
        let model = makeModel(told: told)
        await model.load()

        await model.remove(first)

        #expect(backend.passkeys == [second])
        #expect(model.passkeys == [second])
        #expect(told.told == [[Data([4, 5])]])
        #expect(model.removing == nil)
    }

    @Test func aPasskeyThatCouldNotBeTakenAwayStays() async {
        backend.passkeys = [first]
        let told = StillWorking()
        let model = makeModel(told: told)
        await model.load()
        backend.settingsError = BackendError.server("nope")

        await model.remove(first)

        #expect(model.passkeys == [first])
        #expect(model.errorMessage == "nope")
        #expect(told.told.isEmpty)
    }

    @Test func aSecondTapWhileOneIsBeingTakenAwayDoesNothing() async {
        backend.passkeys = [first, second]
        let gate = AsyncGate()
        let model = makeModel()
        await model.load()
        backend.removalGate = gate

        let removal = Task { await model.remove(first) }
        await gate.arrival()
        #expect(model.removing == first.id)
        await model.remove(second)
        await gate.open()
        await removal.value

        #expect(model.passkeys == [second])
    }

    @Test func aPasskeySaysWhichAppKeepsItWhenThatIsKnown() throws {
        let keeper = try #require(UUID(uuidString: "bada5566-a7aa-401f-bd96-45619a55120d"))
        #expect(Passkey(id: UUID(), credentialID: "a", keeperID: keeper, createdAt: .now).keeper == "1Password")
        #expect(Passkey(id: UUID(), credentialID: "a", keeperID: UUID(), createdAt: .now).keeper == nil)
        #expect(first.keeper == nil)
        #expect(PasskeyKeepers.names.keys.allSatisfy { UUID(uuidString: $0) != nil })
    }

    @Test func applesOwnAddressesCountAsHidden() {
        #expect(LinkedLogin(provider: .apple, email: nil).hidesEmail)
        #expect(LinkedLogin(provider: .apple, email: "x@privaterelay.appleid.com").hidesEmail)
        #expect(!LinkedLogin(provider: .apple, email: "ada@example.com").hidesEmail)
        #expect(!LinkedLogin(provider: .email, email: nil).hidesEmail)
    }
}
