import SwiftUI
import TVBoxDesignSystem
import TVBoxNotifications

/// The in-context invitation on Home to turn on banners, shaped like a system tip: close button in the corner, one action.
struct PushPromptCard: View {
    let push: PushModel

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HStack(alignment: .firstTextBaseline) {
                Label {
                    Text("Know when friends follow you")
                        .font(.headline)
                } icon: {
                    Image(systemName: NotificationsViewConstants.promptSymbol)
                        .foregroundStyle(Palette.accent)
                }
                Spacer(minLength: Metrics.spacingSmall)
                Button("Not Now", systemImage: NotificationsViewConstants.dismissSymbol) { push.dismissPrompt() }
                    .labelStyle(.iconOnly)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Palette.secondaryText)
                    .frame(minWidth: Metrics.minimumTapTarget, minHeight: Metrics.minimumTapTarget)
                    .contentShape(.rect)
                    .accessibilityIdentifier(AccessibilityID.Notifications.notNow)
            }
            Text("Get a notification when someone follows you, or when people you follow rate or finish a show.")
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
            Button {
                Task { await push.turnOn() }
            } label: {
                Text("Turn On Notifications")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: Metrics.minimumTapTarget)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(Palette.prominentFill)
            .accessibilityIdentifier(AccessibilityID.Notifications.turnOn)
        }
        .padding(Metrics.spacingMedium)
        .background(.background.secondary, in: .rect(cornerRadius: Metrics.cardCornerRadius))
    }
}

#Preview {
    PushPromptCard(push: PushModel(
        permission: OfflineNotificationPermission(),
        devices: OfflinePushDeviceBackend(),
        registrar: SilentRemoteRegistrar(),
        environment: .sandbox
    ))
    .padding()
}
