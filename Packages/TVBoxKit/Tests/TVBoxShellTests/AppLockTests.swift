import Foundation
import Synchronization
import SwiftUI
import Testing
import TVBoxShell

@MainActor
struct AppLockTests {
    private func defaults(lockOn: Bool) -> UserDefaults {
        let suite = "app-lock-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        defaults.set(lockOn, forKey: ShellConstants.appLockKey)
        return defaults
    }

    private func lock(available: Bool = true, confirms: Bool = true, on: Bool = true) -> (AppLock, CountingAuthenticator) {
        let authenticator = CountingAuthenticator(canAuthenticate: available, confirms: confirms)
        return (AppLock(authenticator: authenticator, defaults: defaults(lockOn: on)), authenticator)
    }

    @Test func startsUnlockedBeforeAnyoneIsSignedIn() {
        let (appLock, _) = lock()
        #expect(appLock.state == .unlocked)
        #expect(!appLock.isLocked)
    }

    @Test func theAppStaysCoveredUntilTheAccountIsKnownOnlyWhenTheLockIsOn() async {
        let (appLock, _) = lock()
        #expect(appLock.coversApp)
        await appLock.accountChanged(ready: true, freshSignIn: true)
        #expect(appLock.hasDecided)
        #expect(!appLock.coversApp)

        let (unlockedApp, _) = lock(on: false)
        #expect(!unlockedApp.coversApp)
    }

    @Test func anExistingSessionAsksToUnlockOnceTheAppIsInFront() async {
        let (appLock, authenticator) = lock()
        await appLock.sceneChanged(to: .active)
        await appLock.accountChanged(ready: true, freshSignIn: false)
        #expect(appLock.state == .unlocked)
        #expect(authenticator.prompts == 1)
    }

    @Test func aSessionFoundBeforeTheAppIsInFrontWaitsToAsk() async {
        let (appLock, authenticator) = lock()
        await appLock.accountChanged(ready: true, freshSignIn: false)
        #expect(appLock.state == .locked)
        #expect(authenticator.prompts == 0)

        await appLock.sceneChanged(to: .active)
        #expect(appLock.state == .unlocked)
        #expect(authenticator.prompts == 1)
    }

    @Test func aFreshSignInIsNotAskedAgain() async {
        let (appLock, authenticator) = lock()
        await appLock.sceneChanged(to: .active)
        await appLock.accountChanged(ready: true, freshSignIn: true)
        #expect(appLock.state == .unlocked)
        #expect(authenticator.prompts == 0)
    }

    @Test func goingToTheBackgroundLocksAndComingBackAsks() async {
        let (appLock, authenticator) = lock()
        await appLock.sceneChanged(to: .active)
        await appLock.accountChanged(ready: true, freshSignIn: true)

        await appLock.sceneChanged(to: .inactive)
        #expect(appLock.state == .unlocked)
        await appLock.sceneChanged(to: .background)
        #expect(appLock.state == .locked)
        await appLock.sceneChanged(to: .active)
        #expect(appLock.state == .unlocked)
        #expect(authenticator.prompts == 1)
    }

    @Test func aCancelledPromptStaysLockedAndIsNotRepeatedOnItsOwn() async {
        let (appLock, authenticator) = lock(confirms: false)
        await appLock.sceneChanged(to: .active)
        await appLock.accountChanged(ready: true, freshSignIn: false)
        #expect(appLock.state == .locked)

        await appLock.sceneChanged(to: .inactive)
        await appLock.sceneChanged(to: .active)
        #expect(authenticator.prompts == 1)

        await appLock.unlock()
        #expect(authenticator.prompts == 2)
        #expect(appLock.isLocked)
    }

    @Test func aDeviceWithNothingToCheckNeverLocks() async {
        let (appLock, authenticator) = lock(available: false)
        await appLock.sceneChanged(to: .active)
        await appLock.accountChanged(ready: true, freshSignIn: false)
        await appLock.sceneChanged(to: .background)
        #expect(appLock.state == .unlocked)
        #expect(authenticator.prompts == 0)
    }

    @Test func signedOutTheBackgroundDoesNotLock() async {
        let (appLock, _) = lock()
        await appLock.sceneChanged(to: .background)
        #expect(appLock.state == .unlocked)
    }

    @Test func signingOutClearsTheLock() async {
        let (appLock, _) = lock(confirms: false)
        await appLock.accountChanged(ready: true, freshSignIn: false)
        #expect(appLock.isLocked)
        await appLock.accountChanged(ready: false, freshSignIn: false)
        #expect(appLock.state == .unlocked)
    }

    @Test func unlockingWhileUnlockedDoesNothing() async {
        let (appLock, authenticator) = lock()
        await appLock.unlock()
        #expect(authenticator.prompts == 0)
    }

    @Test func aPromptAnsweredAfterSigningOutLeavesTheAppUnlocked() async {
        let gate = CountingAuthenticator(canAuthenticate: true, confirms: false, waits: true)
        let appLock = AppLock(authenticator: gate, defaults: defaults(lockOn: true))
        await appLock.accountChanged(ready: true, freshSignIn: false)
        async let prompt: Void = appLock.unlock()
        await gate.waitForPrompt()
        await appLock.accountChanged(ready: false, freshSignIn: false)
        gate.answer()
        await prompt
        #expect(appLock.state == .unlocked)
    }

    @Test func withTheLockOffNothingEverLocksOrCovers() async {
        let (appLock, authenticator) = lock(on: false)
        await appLock.sceneChanged(to: .active)
        await appLock.accountChanged(ready: true, freshSignIn: false)
        await appLock.sceneChanged(to: .inactive)
        #expect(!appLock.isObscured)
        await appLock.sceneChanged(to: .background)
        #expect(appLock.state == .unlocked)
        #expect(authenticator.prompts == 0)
        #expect(!appLock.isEnabled)
    }

    @Test func turningTheLockOnNeedsTheOwnerAndIsRemembered() async {
        let store = defaults(lockOn: false)
        let authenticator = CountingAuthenticator(canAuthenticate: true, confirms: true)
        let appLock = AppLock(authenticator: authenticator, defaults: store)

        await appLock.setEnabled(true)

        #expect(appLock.isEnabled)
        #expect(authenticator.prompts == 1)
        #expect(AppLock(authenticator: authenticator, defaults: store).isEnabled)
    }

    @Test func aCancelledConfirmationLeavesTheLockOff() async {
        let (appLock, authenticator) = lock(confirms: false, on: false)
        await appLock.setEnabled(true)
        #expect(!appLock.isEnabled)
        #expect(authenticator.prompts == 1)
    }

    @Test func aDeviceWithNothingToCheckCannotTurnTheLockOn() async {
        let (appLock, authenticator) = lock(available: false, on: false)
        #expect(!appLock.isAvailable)
        await appLock.setEnabled(true)
        #expect(!appLock.isEnabled)
        #expect(authenticator.prompts == 0)
    }

    @Test func turningTheLockOffNeedsNoConfirmation() async {
        let (appLock, authenticator) = lock()
        await appLock.setEnabled(false)
        #expect(!appLock.isEnabled)
        #expect(authenticator.prompts == 0)
    }

    @Test func theAppSwitcherSeesACoverWhileTheLockIsOn() async {
        let (appLock, _) = lock()
        await appLock.sceneChanged(to: .active)
        await appLock.accountChanged(ready: true, freshSignIn: true)
        #expect(!appLock.isObscured)

        await appLock.sceneChanged(to: .inactive)
        #expect(appLock.isObscured)
        await appLock.sceneChanged(to: .active)
        #expect(!appLock.isObscured)
    }

    @Test func signedOutTheAppIsNeverCovered() async {
        let (appLock, _) = lock()
        await appLock.sceneChanged(to: .inactive)
        #expect(!appLock.isObscured)
    }

    @Test func theLockNamesTheDevicesCheck() {
        let appLock = AppLock(authenticator: OfflineDeviceAuthenticator(biometry: .touchID, confirms: true))
        #expect(appLock.biometry == .touchID)
        #expect(OfflineDeviceAuthenticator(confirms: true).biometry == .faceID)
    }

    @Test func theOfflineAuthenticatorGivesItsFixedAnswer() async {
        #expect(await OfflineDeviceAuthenticator(confirms: true).authenticate(reason: ""))
        #expect(await !OfflineDeviceAuthenticator(confirms: false).authenticate(reason: ""))
        #expect(!OfflineDeviceAuthenticator(canAuthenticate: false, confirms: true).canAuthenticate)
    }
}

/// Counts prompts and can hold one open until the test answers it.
private final class CountingAuthenticator: DeviceAuthenticator {
    let canAuthenticate: Bool
    let biometry = Biometry.faceID
    private let confirms: Bool
    private let waits: Bool
    private let state = Mutex(PromptState())

    private struct PromptState {
        var prompts = 0
        var pending: CheckedContinuation<Void, Never>?
        var asked: CheckedContinuation<Void, Never>?
    }

    init(canAuthenticate: Bool, confirms: Bool, waits: Bool = false) {
        self.canAuthenticate = canAuthenticate
        self.confirms = confirms
        self.waits = waits
    }

    var prompts: Int {
        state.withLock { $0.prompts }
    }

    func authenticate(reason: String) async -> Bool {
        state.withLock { $0.prompts += 1 }
        guard waits else { return confirms }
        await withCheckedContinuation { continuation in
            let asked = state.withLock { prompt in
                prompt.pending = continuation
                defer { prompt.asked = nil }
                return prompt.asked
            }
            asked?.resume()
        }
        return confirms
    }

    func waitForPrompt() async {
        await withCheckedContinuation { continuation in
            let alreadyAsked = state.withLock { prompt in
                if prompt.pending != nil { return true }
                prompt.asked = continuation
                return false
            }
            if alreadyAsked { continuation.resume() }
        }
    }

    func answer() {
        state.withLock { prompt in
            defer { prompt.pending = nil }
            return prompt.pending
        }?.resume()
    }
}
