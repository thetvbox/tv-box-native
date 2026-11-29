import SwiftUI
import TVBoxAuth
import TVBoxCore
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

extension View {
    /// Offers to report a problem when the phone is shaken, unless the member turned that off in Settings.
    func shakeToReport(isOn: Bool, user: AppUser, backend: any ProblemReportBackend, obscured: Bool) -> some View {
        modifier(ShakeToReport(isOn: isOn, user: user, backend: backend, obscured: obscured))
    }
}

/// The question a shake asks, and the report sheet it opens; only a real shake gets here, so UI tests can't.
private struct ShakeToReport: ViewModifier {
    let isOn: Bool
    let user: AppUser
    let backend: any ProblemReportBackend
    let obscured: Bool
    @State private var offering = false
    @State private var reporting = false

    func body(content: Content) -> some View {
        content
            .confirmationDialog("Report a Problem?", isPresented: $offering, titleVisibility: .visible) {
                Button("Report a Problem") { reporting = true }
            } message: {
                Text("You shook your iPhone. You can turn this off in Settings.")
            }
            .sheet(isPresented: $reporting) {
                ProblemReportSheet(user: user, backend: backend)
                    .privacyCovered(obscured)
            }
            .onShake {
                if isOn { offering = true }
            }
    }
}
