import SwiftUI
import TVBoxNotifications

/// Which pushes TV Box sends beyond friends' news: the Sunday recap and reactions, each kept on the server so it's the same everywhere.
struct PushChoiceToggles: View {
    let weeklyDigest: PushChoiceModel
    let reactions: PushChoiceModel
    let userID: UUID

    var body: some View {
        Group {
            Toggle(isOn: binding(weeklyDigest)) {
                SettingsLabel("Weekly Friends Recap", symbol: SettingsViewConstants.Symbol.recap, tint: .orange)
            }
                .accessibilityIdentifier(AccessibilityID.Settings.weeklyDigest)
            Toggle(isOn: binding(reactions)) {
                SettingsLabel("Reactions", symbol: SettingsViewConstants.Symbol.reactions, tint: .pink)
            }
                .accessibilityIdentifier(AccessibilityID.Settings.reactionPushes)
        }
        .task { await weeklyDigest.load(userID: userID) }
        .task { await reactions.load(userID: userID) }
        .errorAlert(message: weeklyDigest.errorMessage ?? reactions.errorMessage) {
            weeklyDigest.dismissError()
            reactions.dismissError()
        }
    }

    private func binding(_ choice: PushChoiceModel) -> Binding<Bool> {
        Binding(get: { choice.isOn }, set: { on in Task { await choice.set(on, userID: userID) } })
    }
}

#Preview {
    Form {
        PushChoiceToggles(
            weeklyDigest: PushChoiceModel(backend: OfflinePushChoiceBackend()),
            reactions: PushChoiceModel(backend: OfflinePushChoiceBackend()),
            userID: UUID()
        )
    }
}
