import Observation
import SwiftUI

/// Keeps the signed-in app behind Face ID, Touch ID, or the device passcode on launch and after every trip to the background.
@MainActor
@Observable
public final class AppLock {
    public nonisolated enum State: Equatable, Sendable {
        case unlocked
        case locked
        case unlocking
    }

    public private(set) var state: State = .unlocked

    @ObservationIgnored private let authenticator: any DeviceAuthenticator
    @ObservationIgnored private var accountReady = false
    @ObservationIgnored private var sceneActive = false
    @ObservationIgnored private var promptWhenActive = false

    public init(authenticator: any DeviceAuthenticator) {
        self.authenticator = authenticator
    }

    public var isLocked: Bool {
        state != .unlocked
    }

    /// Locks when an existing session opens the app; a fresh sign-in already confirmed who it is.
    public func accountChanged(ready: Bool, freshSignIn: Bool) async {
        accountReady = ready
        guard ready, !freshSignIn, authenticator.canAuthenticate else {
            state = .unlocked
            promptWhenActive = false
            return
        }
        state = .locked
        await promptOrWait()
    }

    /// Locks when the app goes to the background and asks to unlock once it is back in front.
    public func sceneChanged(to phase: ScenePhase) async {
        sceneActive = phase == .active
        if phase == .background, accountReady, authenticator.canAuthenticate {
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

    private func promptOrWait() async {
        guard sceneActive else {
            promptWhenActive = true
            return
        }
        promptWhenActive = false
        await unlock()
    }
}
