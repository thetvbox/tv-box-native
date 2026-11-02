import Foundation

/// Which APNs servers this build's device token belongs to.
public nonisolated enum PushEnvironment: String, Sendable {
    case sandbox
    case production
}
