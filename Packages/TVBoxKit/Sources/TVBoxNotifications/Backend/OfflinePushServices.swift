import Foundation
import Synchronization

/// A permission for UI tests and previews that starts unanswered and says yes when asked.
public nonisolated final class OfflineNotificationPermission: NotificationPermission {
    private let answer: Mutex<PushAuthorization>

    public init(answer: PushAuthorization = .notDetermined) {
        self.answer = Mutex(answer)
    }

    public func status() async -> PushAuthorization {
        answer.withLock { $0 }
    }

    public func requestAlerts() async -> PushAuthorization {
        answer.withLock { answer in
            if answer == .notDetermined || answer == .provisional { answer = .authorized }
            return answer
        }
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

/// The digest choice kept in memory, starting on, for UI tests and previews.
public nonisolated final class OfflineWeeklyDigestBackend: WeeklyDigestBackend {
    private let on = Mutex(true)

    public init() {}

    public func isOn(userID: UUID) async throws -> Bool {
        on.withLock { $0 }
    }

    public func set(on newValue: Bool, userID: UUID) async throws {
        on.withLock { $0 = newValue }
    }
}
