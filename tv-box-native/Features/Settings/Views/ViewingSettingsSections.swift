import SwiftUI
import TVBoxDesignSystem
import TVBoxShell

/// Whether episodes after the next one hide their stills and summaries.
struct EpisodeSettingsSection: View {
    let viewing: ViewingPreferences

    var body: some View {
        Section {
            Toggle(isOn: Binding(get: { viewing.hidesSpoilers }, set: { viewing.setHidesSpoilers($0) })) {
                Label("Hide Spoilers", systemImage: SettingsViewConstants.spoilerSymbol)
            }
            .accessibilityIdentifier(AccessibilityID.Settings.hideSpoilers)
        } header: {
            SectionTitle("Episodes")
        } footer: {
            Text("Blurs the stills and summaries of episodes after the next one you'll watch. Tap one to reveal it.")
                .foregroundStyle(Palette.secondaryText)
        }
    }
}

/// Report a Problem, and whether shaking the phone offers it, as in Maps and Feedback Assistant.
struct SupportSettingsSection: View {
    let viewing: ViewingPreferences
    let onReport: () -> Void

    var body: some View {
        Section {
            Button(action: onReport) {
                Label("Report a Problem", systemImage: SettingsViewConstants.reportSymbol)
            }
            .accessibilityIdentifier(AccessibilityID.Settings.reportProblem)
            Toggle(isOn: Binding(get: { viewing.reportsOnShake }, set: { viewing.setReportsOnShake($0) })) {
                Label("Shake to Report", systemImage: SettingsViewConstants.shakeSymbol)
            }
            .accessibilityIdentifier(AccessibilityID.Settings.reportOnShake)
        } header: {
            SectionTitle("Support")
        } footer: {
            Text("Reports go to the TV Box team as a GitHub issue you can follow.")
                .foregroundStyle(Palette.secondaryText)
        }
    }
}

#Preview {
    let viewing = ViewingPreferences()
    Form {
        EpisodeSettingsSection(viewing: viewing)
        SupportSettingsSection(viewing: viewing) {}
    }
}
