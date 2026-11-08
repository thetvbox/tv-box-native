import Foundation

/// Confirms the person holding the device is its owner, with Face ID, Touch ID, or the device passcode.
public nonisolated protocol DeviceAuthenticator: Sendable {
    /// False when the device has no passcode or biometrics to check against.
    var canAuthenticate: Bool { get }

    /// The check this device uses.
    var biometry: Biometry { get }

    /// Asks the person to confirm; true when they did.
    func authenticate(reason: String) async -> Bool
}

/// A fixed answer for UI tests and previews.
public nonisolated struct OfflineDeviceAuthenticator: DeviceAuthenticator {
    public let canAuthenticate: Bool
    public let biometry: Biometry
    private let confirms: Bool

    public init(canAuthenticate: Bool = true, biometry: Biometry = .faceID, confirms: Bool) {
        self.canAuthenticate = canAuthenticate
        self.biometry = biometry
        self.confirms = confirms
    }

    public func authenticate(reason: String) async -> Bool {
        confirms
    }
}
