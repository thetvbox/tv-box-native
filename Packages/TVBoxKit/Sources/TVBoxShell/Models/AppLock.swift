import Foundation
import Observation
import SwiftUI

/// When turned on, keeps the signed-in app behind Face ID, Touch ID, or the passcode on launch and after every trip to the background.
@MainActor
@Observable
public final class AppLock {
    public nonisolated enum State: Equatable, Sendable {
        case unlocked
        case locked
        case unlocking
    }

    public private(set) var state: State = .unlocked
    public private(set) var isEnabled: Bool
    public private(set) var isObscured = false
    /// False until the first account is known, so a saved session's shows never appear before the lock decides to cover them.
    public private(set) var hasDecided = false

    @ObservationIgnored private let authenticator: any DeviceAuthenticator
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var accountReady = false
    @ObservationIgnored private var sceneActive = false
    @ObservationIgnored private var promptWhenActive = false

    public init(authenticator: any DeviceAuthenticator, defaults: UserDefaults = .standard) {
        self.authenticator = authenticator
        self.defaults = defaults
        isEnabled = defaults.bool(forKey: ShellConstants.appLockKey)
    }

    public var isLocked: Bool {
        state != .unlocked
    }

    /// Whether the app should stay covered right now: locked, or not yet sure it won't be.
    public var coversApp: Bool {
        isLocked || (!hasDecided && lockApplies)
    }

    /// False when the device has no passcode or biometrics, so the setting can't be turned on.
    public var isAvailable: Bool {
        authenticator.canAuthenticate
    }

    public var biometry: Biometry {
        authenticator.biometry
    }

    /// Turns the lock on once the person confirms it's them, or turns it off.
    public func setEnabled(_ enabled: Bool) async {
        if enabled {
            guard authenticator.canAuthenticate else { return }
            let reason = String(localized: "Turn on the app lock", bundle: .module)
            guard await authenticator.authenticate(reason: reason) else { return }
        }
        isEnabled = enabled
        defaults.set(enabled, forKey: ShellConstants.appLockKey)
    }

    /// Locks when an existing session opens the app; a fresh sign-in already confirmed who it is.
    public func accountChanged(ready: Bool, freshSignIn: Bool) async {
        hasDecided = true
        accountReady = ready
        if !ready { isObscured = false }
        guard ready, !freshSignIn, lockApplies else {
            state = .unlocked
            promptWhenActive = false
            return
        }
        state = .locked
        await promptOrWait()
    }

    /// Covers the app in the app switcher, locks it in the background, and asks to unlock once it is back in front.
    public func sceneChanged(to phase: ScenePhase) async {
        sceneActive = phase == .active
        isObscured = !sceneActive && accountReady && lockApplies
        if phase == .background, accountReady, lockApplies {
            state = .locked
            promptWhenActive = true
        } else if sceneActive, promptWhenActive {
            await promptOrWait()
        }
    }

    /// Asks the person to confirm it's them; stays locked if they cancel.
    public func unlock() async {
        guard state == .locked else { return }
        state = .unlocking
        let confirmed = await authenticator.authenticate(reason: String(localized: "Unlock TV Box", bundle: .module))
        guard state == .unlocking else { return }
        state = confirmed ? .unlocked : .locked
    }

    private var lockApplies: Bool {
        isEnabled && authenticator.canAuthenticate
    }

    private func promptOrWait() async {
        guard sceneActive else {
            promptWhenActive = true
            return
        }
        promptWhenActive = false
        await unlock()
    }
}
