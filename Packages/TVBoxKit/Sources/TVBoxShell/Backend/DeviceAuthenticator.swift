import Foundation

/// Confirms the person holding the device is its owner, with Face ID, Touch ID, or the device passcode.
public nonisolated protocol DeviceAuthenticator: Sendable {
    /// False when the device has no passcode or biometrics to check against.
    var canAuthenticate: Bool { get }

    /// Asks the person to confirm; true when they did.
    func authenticate(reason: String) async -> Bool
}

/// A fixed answer for UI tests and previews.
public nonisolated struct OfflineDeviceAuthenticator: DeviceAuthenticator {
    public let canAuthenticate: Bool
    private let confirms: Bool

    public init(canAuthenticate: Bool = true, confirms: Bool) {
        self.canAuthenticate = canAuthenticate
        self.confirms = confirms
    }

    public func authenticate(reason: String) async -> Bool {
        confirms
    }
}
