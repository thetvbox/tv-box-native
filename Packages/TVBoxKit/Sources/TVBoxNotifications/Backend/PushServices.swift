import Foundation

/// The system notification permission: the current answer, quiet delivery without a prompt, and the banner prompt.
public nonisolated protocol NotificationPermission: Sendable {
    func status() async -> PushAuthorization
    func requestQuietDelivery() async -> PushAuthorization
    func requestAlerts() async -> PushAuthorization
}

/// Asks iOS for this phone's APNs device token.
public protocol RemoteNotificationRegistrar {
    func register()
}

/// Saves and removes this phone's APNs token for the signed-in member.
public nonisolated protocol PushDeviceBackend: Sendable {
    func register(token: String, environment: PushEnvironment) async throws
    func unregister(token: String) async throws
}
