import LocalAuthentication
import TVBoxShell

/// Face ID, Touch ID, or the device passcode through LocalAuthentication.
nonisolated struct LocalDeviceAuthenticator: DeviceAuthenticator {
    var canAuthenticate: Bool {
        LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
    }

    func authenticate(reason: String) async -> Bool {
        (try? await LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)) ?? false
    }
}
