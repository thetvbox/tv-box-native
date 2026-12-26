import SwiftUI
import TVBoxNotifications

/// Which pushes TV Box sends beyond friends' news: the Sunday recap and reactions, each kept on the server so it's the same everywhere.
struct PushChoiceToggles: View {
    let weeklyDigest: PushChoiceModel
    let reactions: PushChoiceModel
    let userID: UUID

    var body: some View {
        toggle(weeklyDigest, id: AccessibilityID.Settings.weeklyDigest) {
            SettingsLabel("Weekly Friends Recap", symbol: SettingsViewConstants.Symbol.recap, tint: .orange)
        }
        toggle(reactions, id: AccessibilityID.Settings.reactionPushes) {
            SettingsLabel("Reactions", symbol: SettingsViewConstants.Symbol.reactions, tint: .pink)
        }
    }

    private func toggle(_ choice: PushChoiceModel, id: String, label: () -> SettingsLabel) -> some View {
        Toggle(isOn: Binding(get: { choice.isOn }, set: { on in Task { await choice.set(on, userID: userID) } }), label: label)
            .accessibilityIdentifier(id)
            .task { await choice.load(userID: userID) }
            .errorAlert(message: choice.errorMessage, dismiss: choice.dismissError)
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
