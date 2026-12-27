import Foundation
import Testing
import TVBoxAuth
import TVBoxCore
import TVBoxTestSupport

/// Who gets to look around before signing in: only someone on an iPhone nobody has had an account on.
@MainActor
struct LookingAroundTests {
    private let defaults = TestDefaults()
    private let backend = FakeAuthBackend()

    private func model(earlierSigns: [String] = []) -> AuthModel {
        AuthModel(backend: backend, history: DeviceHistory(defaults: defaults.values, earlierSigns: earlierSigns))
    }

    @Test func aNewIPhoneOpensToLookAround() async {
        let model = model()
        await model.resolveAccount()
        #expect(model.phase == .browsing)
        #expect(!model.phase.isReady)
    }

    @Test func someoneWhoSignsOutGetsTheWelcomePageFromThenOn() async {
        backend.resolution = .account(.sample())
        let model = model()
        await model.resolveAccount()
        await model.signOut()
        #expect(model.phase == .signedOut)

        backend.resolution = .signedOut
        let later = self.model()
        await later.resolveAccount()
        #expect(later.phase == .signedOut)
    }

    @Test func someoneSignedOutByAnEarlierVersionGetsTheWelcomePageToo() async {
        defaults.values.set("1.3", forKey: "earlier")
        let model = model(earlierSigns: ["earlier"])
        await model.resolveAccount()
        #expect(model.phase == .signedOut)
    }

    @Test func theRealOneReadsTheSessionFromTheServer() async {
        let server = StubServer { _ in .empty(status: 401) }
        let model = AuthModel.supabase(
            client: server.makeClient(), linkClient: server.makeClient(), appCheck: NoAppCheck(),
            history: DeviceHistory(defaults: defaults.values)
        )
        await model.resolveAccount()
        #expect(model.phase == .browsing)
    }

    @Test func leavingBeforeMakingAnAccountGoesBackToLookingAround() async {
        backend.resolution = .needsAccount
        let model = model()
        await model.resolveAccount()
        #expect(model.phase == .linkOrCreate)
        await model.signOut()
        #expect(model.phase == .browsing)
    }

    @Test func thePageStaysWhileSigningInIsChecked() async {
        let model = model()
        await model.resolveAccount()
        backend.resolution = .needsAccount
        var phases: [AuthPhase] = []
        model.beforeLeavingBrowsing = { phases.append(model.phase) }
        await model.signInWithPasskey { _ in
            phases.append(model.phase)
            return .sample
        }
        #expect(phases == [.browsing, .browsing])
        #expect(model.phase == .linkOrCreate)
    }
}
