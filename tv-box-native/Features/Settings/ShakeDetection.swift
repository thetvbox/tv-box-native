import SwiftUI
import UIKit

extension UIWindow {
    /// Tells the app the phone was shaken, so it can offer to report a problem.
    override open func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        if motion == .motionShake {
            NotificationCenter.default.post(name: .deviceDidShake, object: nil)
        }
        super.motionEnded(motion, with: event)
    }
}

extension Notification.Name {
    static let deviceDidShake = Notification.Name(SettingsViewConstants.shakeNotification)
}

extension View {
    /// Runs the action each time the phone is shaken.
    func onShake(perform action: @escaping @MainActor () -> Void) -> some View {
        task {
            for await _ in NotificationCenter.default.notifications(named: .deviceDidShake) {
                action()
            }
        }
    }
}
