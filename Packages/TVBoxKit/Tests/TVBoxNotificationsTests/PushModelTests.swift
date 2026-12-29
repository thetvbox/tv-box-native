import Foundation
import Synchronization
import Testing
@testable import TVBoxNotifications
import TVBoxTestSupport

@MainActor
struct PushModelTests {
    private let token = Data([0x0a, 0xff, 0x00, 0x42])

    private let suite = TestDefaults()
    private var defaults: UserDefaults { suite.values }

    private func makeModel(
        _ permission: FakePermission,
        devices: FakeDevices = FakeDevices(),
        registrar: FakeRegistrar = FakeRegistrar(),
        clock: TestClock = TestClock()
    ) -> PushModel {
        PushModel(
            permission: permission,
            devices: devices,
            registrar: registrar,
            environment: .sandbox,
            defaults: defaults,
            now: { clock.now }
        )
    }

    @Test func aNewMemberIsAskedOnlyOnceTheresSomethingToHearAboutAndThenThePhoneRegisters() async {
        let permission = FakePermission(status: .notDetermined)
        let registrar = FakeRegistrar()
        let model = makeModel(permission, registrar: registrar)

        await model.accountReady()
        #expect(permission.alertRequests == 0)
        #expect(registrar.registrations == 0)

        await model.hasNewsToSend()

        #expect(model.authorization == .authorized)
        #expect(permission.alertRequests == 1)
        #expect(registrar.registrations == 1)
    }

    @Test func someoneWithNoShowGetsQuietDeliveryWithNoPromptOrTokenUntilTheresNews() async {
        let permission = FakePermission(status: .notDetermined)
        let registrar = FakeRegistrar()
        let model = makeModel(permission, registrar: registrar)
        await model.allowQuietly()
        #expect(permission.quietRequests == 0)

        await model.accountReady()
        await model.allowQuietly()
        await model.allowQuietly()
        await model.refresh()

        #expect(model.authorization == .provisional)
        #expect(permission.quietRequests == 1)
        #expect(permission.alertRequests == 0)
        #expect(registrar.registrations == 0)

        await model.hasNewsToSend()

        #expect(model.authorization == .authorized)
        #expect(permission.alertRequests == 1)
        #expect(registrar.registrations == 1)
    }

    @Test func aMemberWhoTurnedNotificationsOffIsNotAskedOrRegistered() async {
        let permission = FakePermission(status: .denied)
        let registrar = FakeRegistrar()
        let model = makeModel(permission, registrar: registrar)

        await model.accountReady()
        await model.hasNewsToSend()

        #expect(permission.alertRequests == 0)
        #expect(registrar.registrations == 0)
    }

    @Test func nobodySignedInIsAsked() async {
        let permission = FakePermission(status: .notDetermined)
        await makeModel(permission).hasNewsToSend()
        #expect(permission.alertRequests == 0)
    }

    @Test func aMemberOnQuietDeliveryIsAskedOnceAndNeverAgain() async {
        let declined = FakePermission(status: .provisional, answersAlerts: .provisional)
        for _ in 1...2 {
            let model = makeModel(declined)
            await model.accountReady()
            await model.hasNewsToSend()
        }

        #expect(declined.alertRequests == 1)
    }

    @Test func settingsCanShowThePromptToSomeoneWhoHasNotAnswered() async {
        let permission = FakePermission(status: .provisional, answersAlerts: .provisional)
        let model = makeModel(permission)
        await model.accountReady()
        await model.hasNewsToSend()
        permission.answer = .notDetermined

        await model.turnOn()

        #expect(permission.alertRequests == 2)
        #expect(model.authorization == .provisional)
    }

    @Test func theTokenIsSavedAsHexForTheSignedInMember() async {
        let devices = FakeDevices()
        let model = makeModel(FakePermission(status: .authorized), devices: devices)
        await model.accountReady()

        await model.received(deviceToken: token)

        #expect(devices.registered == ["0aff0042"])
        #expect(devices.environments == [.sandbox])
    }

    @Test func theSameTokenIsSavedOnceAnHourAndAgainForWhoeverSignsInNext() async {
        let (devices, clock) = (FakeDevices(), TestClock())
        let model = makeModel(FakePermission(status: .authorized), devices: devices, clock: clock)
        await model.accountReady()
        await model.received(deviceToken: token)
        await model.received(deviceToken: token)
        #expect(devices.registered.count == 1)

        clock.advance(by: NotificationsConstants.tokenSavedInterval)
        await model.received(deviceToken: token)
        #expect(devices.registered.count == 2)

        await model.signOut()
        await model.accountReady()
        await model.received(deviceToken: token)
        #expect(devices.registered.count == 3)
    }

    @Test func aTokenThatArrivesSignedOutIsKeptButNotSaved() async {
        let devices = FakeDevices()
        let model = makeModel(FakePermission(status: .authorized), devices: devices)

        await model.received(deviceToken: token)
        #expect(devices.registered.isEmpty)

        await model.signOut()
        #expect(devices.removed.isEmpty)
    }

    @Test func signingOutRemovesThisPhoneOnce() async {
        let devices = FakeDevices()
        let model = makeModel(FakePermission(status: .authorized), devices: devices)
        await model.accountReady()
        await model.received(deviceToken: token)

        await model.signOut()
        await model.signOut()

        #expect(devices.removed == ["0aff0042"])
    }

    @Test func signingOutBeforeAnyTokenRemovesNothing() async {
        let devices = FakeDevices()
        let model = makeModel(FakePermission(status: .authorized), devices: devices)
        await model.accountReady()

        await model.signOut()

        #expect(devices.removed.isEmpty)
    }

    @Test func failuresToSaveOrRemoveTheTokenAreLoggedNotThrown() async {
        let devices = FakeDevices(fails: true)
        let model = makeModel(FakePermission(status: .authorized), devices: devices)
        await model.accountReady()

        await model.received(deviceToken: token)
        await model.signOut()

        #expect(devices.registered.isEmpty)
        #expect(devices.removed.isEmpty)
    }

    @Test func anEndedSessionStopsSavingTokens() async {
        let devices = FakeDevices()
        let model = makeModel(FakePermission(status: .authorized), devices: devices)
        await model.accountReady()

        model.accountEnded()
        await model.received(deviceToken: token)

        #expect(devices.registered.isEmpty)
    }

    @Test func refreshingPicksUpAChangeMadeInSettings() async {
        let permission = FakePermission(status: .denied)
        let registrar = FakeRegistrar()
        let model = makeModel(permission, registrar: registrar)
        await model.refresh()
        #expect(registrar.registrations == 0)

        await model.accountReady()
        permission.answer = .authorized
        await model.refresh()

        #expect(model.authorization == .authorized)
        #expect(registrar.registrations == 1)
    }

    @Test func refreshingSignedOutDoesNotRegister() async {
        let registrar = FakeRegistrar()
        let model = makeModel(FakePermission(status: .authorized), registrar: registrar)

        await model.refresh()

        #expect(model.authorization == .authorized)
        #expect(registrar.registrations == 0)
    }

    @Test func onlyQuietOrFullPermissionDelivers() {
        #expect(PushAuthorization.provisional.allowsDelivery)
        #expect(PushAuthorization.authorized.allowsDelivery)
        #expect(!PushAuthorization.denied.allowsDelivery)
        #expect(!PushAuthorization.notDetermined.allowsDelivery)
    }
}

private final class FakePermission: NotificationPermission {
    private struct State {
        var status: PushAuthorization
        var alertAnswer: PushAuthorization
        var alertRequests = 0
        var quietRequests = 0
    }

    private let state: Mutex<State>

    init(status: PushAuthorization, answersAlerts: PushAuthorization = .authorized) {
        state = Mutex(State(status: status, alertAnswer: answersAlerts))
    }

    var answer: PushAuthorization {
        get { state.withLock { $0.status } }
        set { state.withLock { $0.status = newValue } }
    }

    var alertRequests: Int { state.withLock { $0.alertRequests } }
    var quietRequests: Int { state.withLock { $0.quietRequests } }

    func status() async -> PushAuthorization {
        answer
    }

    func requestAlerts() async -> PushAuthorization {
        state.withLock { state in
            state.alertRequests += 1
            state.status = state.alertAnswer
            return state.status
        }
    }

    func requestQuietDelivery() async -> PushAuthorization {
        state.withLock { state in
            state.quietRequests += 1
            state.status = .provisional
            return state.status
        }
    }
}

private final class FakeDevices: PushDeviceBackend {
    private struct State {
        var registered: [String] = []
        var environments: [PushEnvironment] = []
        var removed: [String] = []
    }

    private let state = Mutex(State())
    private let fails: Bool

    init(fails: Bool = false) {
        self.fails = fails
    }

    var registered: [String] { state.withLock { $0.registered } }
    var environments: [PushEnvironment] { state.withLock { $0.environments } }
    var removed: [String] { state.withLock { $0.removed } }

    func register(token: String, environment: PushEnvironment) async throws {
        if fails { throw TestError() }
        state.withLock { state in
            state.registered.append(token)
            state.environments.append(environment)
        }
    }

    func unregister(token: String) async throws {
        if fails { throw TestError() }
        state.withLock { $0.removed.append(token) }
    }
}

@MainActor
private final class FakeRegistrar: RemoteNotificationRegistrar {
    private(set) var registrations = 0

    func register() {
        registrations += 1
    }
}
