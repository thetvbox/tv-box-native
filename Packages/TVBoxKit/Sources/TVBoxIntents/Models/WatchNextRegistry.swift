import Foundation
import Synchronization

/// Holds the app's `WatchNextService` for the intents and queries, which the system creates on its own.
public enum WatchNextRegistry {
    private static let registered = Mutex<(any WatchNextService)?>(nil)

    /// The app registers its service as it launches, before the system runs any intent.
    public static func register(_ service: any WatchNextService) {
        registered.withLock { $0 = service }
    }

    /// The registered service; until the app has launched there's no library to act on.
    public static func service() throws -> any WatchNextService {
        guard let service = registered.withLock({ $0 }) else { throw WatchNextError.signedOut }
        return service
    }
}
