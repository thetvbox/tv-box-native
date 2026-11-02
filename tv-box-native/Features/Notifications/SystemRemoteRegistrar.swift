import TVBoxNotifications
import UIKit

/// Asks iOS for this phone's APNs token; the app delegate receives it.
struct SystemRemoteRegistrar: RemoteNotificationRegistrar {
    func register() {
        UIApplication.shared.registerForRemoteNotifications()
    }
}
