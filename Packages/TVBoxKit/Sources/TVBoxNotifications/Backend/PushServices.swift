import Foundation

/// The system notification permission: the current answer, iOS's prompt for alerts, badges, and sounds, and quiet delivery without one.
public nonisolated protocol NotificationPermission: Sendable {
    func status() async -> PushAuthorization
    func requestAlerts() async -> PushAuthorization
    func requestQuietDelivery() async -> PushAuthorization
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

/// Whether the member gets one kind of push, such as the Sunday digest or reactions; it's on unless they turned it off.
public nonisolated protocol PushChoiceBackend: Sendable {
    func isOn(userID: UUID) async throws -> Bool
    func set(on: Bool, userID: UUID) async throws
}
