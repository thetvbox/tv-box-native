import SwiftUI
import TVBoxNotifications

/// Whether this phone tells the member about new episodes, and at what time of day.
struct EpisodeAlertSettings: View {
    let alerts: EpisodeAlerts

    var body: some View {
        Toggle(isOn: Binding(get: { alerts.isOn }, set: { on in withAnimation { alerts.setOn(on) } })) {
            SettingsLabel("New Episodes", symbol: SettingsViewConstants.Symbol.newEpisodes, tint: .indigo)
        }
        .accessibilityIdentifier(AccessibilityID.Settings.newEpisodes)
        if alerts.isOn {
            DatePicker(selection: Binding(get: { alerts.time }, set: alerts.setTime), displayedComponents: .hourAndMinute) {
                SettingsLabel("Time for New Episodes", symbol: SettingsViewConstants.Symbol.alertTime, tint: .gray)
            }
            .accessibilityIdentifier(AccessibilityID.Settings.newEpisodesTime)
        }
    }
}

#Preview {
    Form {
        EpisodeAlertSettings(alerts: EpisodeAlerts(center: OfflineAlertCenter()))
    }
}
