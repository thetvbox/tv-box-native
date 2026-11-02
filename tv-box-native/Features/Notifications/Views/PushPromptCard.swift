import SwiftUI
import TVBoxDesignSystem
import TVBoxNotifications

/// The in-context invitation on Home to turn on banners, asked at a moment that explains why.
struct PushPromptCard: View {
    let push: PushModel

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            Label {
                Text("Know when friends follow you")
                    .font(.headline)
            } icon: {
                Image(systemName: NotificationsViewConstants.promptSymbol)
                    .foregroundStyle(Palette.accent)
            }
            Text("Get a notification when someone follows you, or when people you follow rate or finish a show.")
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
            GlassActionButton(title: "Turn On Notifications", style: .prominent) {
                Task { await push.turnOn() }
            }
            .accessibilityIdentifier(AccessibilityID.Notifications.turnOn)
            SecondaryTextButton(title: "Not Now") { push.dismissPrompt() }
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier(AccessibilityID.Notifications.notNow)
        }
        .padding(Metrics.spacingMedium)
        .glassEffect(.regular, in: .rect(cornerRadius: Metrics.cardCornerRadius))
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
