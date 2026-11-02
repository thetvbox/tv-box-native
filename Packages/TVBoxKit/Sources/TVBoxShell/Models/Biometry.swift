import Foundation

/// How this device confirms its owner, so the app can name it the way iOS does.
public nonisolated enum Biometry: Sendable, Equatable {
    case faceID
    case touchID
    case opticID
    case passcode
}
