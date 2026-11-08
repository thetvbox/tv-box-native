import Foundation

/// A fixed permission answer for UI tests and previews.
public nonisolated struct OfflineNotificationPermission: NotificationPermission {
    private let answer: PushAuthorization

    public init(answer: PushAuthorization = .provisional) {
        self.answer = answer
    }

    public func status() async -> PushAuthorization {
        answer
    }

    public func requestQuietDelivery() async -> PushAuthorization {
        answer
    }

    public func requestAlerts() async -> PushAuthorization {
        .authorized
    }
}

/// A device backend that saves nothing, so UI tests never reach the network.
public nonisolated struct OfflinePushDeviceBackend: PushDeviceBackend {
    public init() {}

    public func register(token: String, environment: PushEnvironment) async throws {}

    public func unregister(token: String) async throws {}
}

/// A registrar that never asks iOS, for UI tests and previews.
public struct SilentRemoteRegistrar: RemoteNotificationRegistrar {
    public init() {}

    public func register() {}
}
