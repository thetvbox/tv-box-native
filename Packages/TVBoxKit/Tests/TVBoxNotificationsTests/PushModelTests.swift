import Foundation
import Synchronization
import Testing
@testable import TVBoxNotifications
import TVBoxTestSupport

@MainActor
struct PushModelTests {
    private let token = Data([0x0a, 0xff, 0x00, 0x42])

    private func freshDefaults() -> UserDefaults {
        let suite = "push-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    private func makeModel(
        _ permission: FakePermission,
        devices: FakeDevices = FakeDevices(),
        registrar: FakeRegistrar = FakeRegistrar(),
        defaults: UserDefaults? = nil
    ) -> PushModel {
        PushModel(
            permission: permission,
            devices: devices,
            registrar: registrar,
            environment: .sandbox,
            defaults: defaults ?? freshDefaults()
        )
    }

    @Test func aNewMemberGetsQuietDeliveryWithoutAPromptAndThePhoneRegisters() async {
        let permission = FakePermission(status: .notDetermined)
        let registrar = FakeRegistrar()
        let model = makeModel(permission, registrar: registrar)

        await model.accountReady()

        #expect(model.authorization == .provisional)
        #expect(permission.quietRequests == 1)
        #expect(permission.alertRequests == 0)
        #expect(registrar.registrations == 1)
        #expect(model.showsPrompt)
    }

    @Test func aMemberWhoTurnedNotificationsOffIsNotAskedOrRegistered() async {
        let permission = FakePermission(status: .denied)
        let registrar = FakeRegistrar()
        let model = makeModel(permission, registrar: registrar)

        await model.accountReady()

        #expect(permission.quietRequests == 0)
        #expect(registrar.registrations == 0)
        #expect(!model.showsPrompt)
    }

    @Test func turningOnAsksForBannersAndHidesTheCardForGood() async {
        let defaults = freshDefaults()
        let model = makeModel(FakePermission(status: .provisional), defaults: defaults)
        await model.accountReady()

        await model.turnOn()

        #expect(model.authorization == .authorized)
        #expect(!model.showsPrompt)
        #expect(makeModel(FakePermission(status: .provisional), defaults: defaults).isPromptDismissed)
    }

    @Test func dismissingTheCardKeepsQuietDelivery() async {
        let model = makeModel(FakePermission(status: .provisional))
        await model.accountReady()

        model.dismissPrompt()

        #expect(!model.showsPrompt)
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

/// A permission whose answer the test sets, counting each kind of request.
private final class FakePermission: NotificationPermission {
    private struct State {
        var status: PushAuthorization
        var quietRequests = 0
        var alertRequests = 0
    }

    private let state: Mutex<State>

    init(status: PushAuthorization) {
        state = Mutex(State(status: status))
    }

    var answer: PushAuthorization {
        get { state.withLock { $0.status } }
        set { state.withLock { $0.status = newValue } }
    }

    var quietRequests: Int { state.withLock { $0.quietRequests } }
    var alertRequests: Int { state.withLock { $0.alertRequests } }

    func status() async -> PushAuthorization {
        answer
    }

    func requestQuietDelivery() async -> PushAuthorization {
        state.withLock { state in
            state.quietRequests += 1
            state.status = .provisional
            return state.status
        }
    }

    func requestAlerts() async -> PushAuthorization {
        state.withLock { state in
            state.alertRequests += 1
            state.status = .authorized
            return state.status
        }
    }
}

/// Records saved and removed tokens, or fails every call.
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

/// Counts how often iOS was asked for a token.
@MainActor
private final class FakeRegistrar: RemoteNotificationRegistrar {
    private(set) var registrations = 0

    func register() {
        registrations += 1
    }
}
