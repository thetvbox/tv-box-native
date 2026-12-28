import Foundation

/// What the member allowed for this app's notifications in iOS Settings.
public nonisolated enum PushAuthorization: Sendable, Equatable {
    case notDetermined
    case provisional
    case authorized
    case denied

    /// True when iOS delivers pushes, quietly or with banners.
    public var allowsDelivery: Bool {
        self == .provisional || self == .authorized
    }
}
