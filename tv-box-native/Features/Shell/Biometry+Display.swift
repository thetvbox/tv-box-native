import SwiftUI
import TVBoxShell

extension Biometry {
    /// The name iOS uses for this check, as in "Require Face ID".
    var requireTitle: LocalizedStringKey {
        switch self {
        case .faceID: return "Require Face ID"
        case .touchID: return "Require Touch ID"
        case .opticID: return "Require Optic ID"
        case .passcode: return "Require Passcode"
        }
    }

    var unlockTitle: LocalizedStringKey {
        switch self {
        case .faceID: return "Unlock with Face ID"
        case .touchID: return "Unlock with Touch ID"
        case .opticID: return "Unlock with Optic ID"
        case .passcode: return "Unlock with Passcode"
        }
    }

    var symbol: String {
        switch self {
        case .faceID: return ShellViewConstants.Symbol.faceID
        case .touchID: return ShellViewConstants.Symbol.touchID
        case .opticID: return ShellViewConstants.Symbol.opticID
        case .passcode: return ShellViewConstants.Symbol.passcode
        }
    }
}
