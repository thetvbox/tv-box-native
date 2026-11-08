import SwiftUI
import TVBoxDesignSystem
import TVBoxShell

/// Covers the app until the person unlocks it with Face ID, Touch ID, Optic ID, or the passcode.
struct AppLockView: View {
    let appLock: AppLock

    var body: some View {
        VStack(spacing: Metrics.spacingLarge) {
            Image(systemName: appLock.biometry.symbol)
                .font(.system(size: ShellViewConstants.lockSymbolSize))
                .foregroundStyle(Palette.accent)
                .symbolEffect(.pulse, isActive: appLock.state == .unlocking)
                .accessibilityHidden(true)
            Text("TV Box is locked")
                .font(.title2.bold())
                .accessibilityIdentifier(AccessibilityID.Lock.title)
            GlassActionButton(title: appLock.biometry.unlockTitle, style: .prominent) {
                Task { await appLock.unlock() }
            }
            .disabled(appLock.state == .unlocking)
            .accessibilityIdentifier(AccessibilityID.Lock.unlock)
            .frame(maxWidth: Metrics.formMaxWidth)
        }
        .padding(.horizontal, Metrics.spacingLarge)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
        .accessibilityAddTraits(.isModal)
    }
}

#Preview {
    AppLockView(appLock: AppLock(authenticator: OfflineDeviceAuthenticator(confirms: false)))
}
