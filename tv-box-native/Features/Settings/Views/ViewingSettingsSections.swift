import SwiftUI
import TVBoxDesignSystem
import TVBoxShell

/// Whether episodes after the next one hide their stills and summaries.
struct EpisodeSettingsSection: View {
    let viewing: ViewingPreferences

    var body: some View {
        Section {
            Toggle(isOn: Binding(get: { viewing.hidesSpoilers }, set: { viewing.setHidesSpoilers($0) })) {
                SettingsLabel("Hide Spoilers", symbol: SettingsViewConstants.Symbol.spoiler, tint: .indigo)
            }
            .accessibilityIdentifier(AccessibilityID.Settings.hideSpoilers)
        } header: {
            SectionTitle("Episodes")
        } footer: {
            Text("Hides names, stills, and summaries past your next episode, on shows and in friends' diaries. Tap one to reveal it.")
                .foregroundStyle(Palette.secondaryText)
        }
    }
}

/// Import Watch History, which opens its own sheet, as setup flows in the Settings app do.
struct HistorySettingsSection: View {
    let onImport: () -> Void

    var body: some View {
        Section {
            Button(action: onImport) {
                SettingsLabel("Import Watch History", symbol: SettingsViewConstants.Symbol.importHistory, tint: .blue)
            }
            .accessibilityIdentifier(AccessibilityID.ImportHistory.open)
        } header: {
            SectionTitle("History")
        } footer: {
            Text("From a photo of a poster, a screenshot, a list, or an export from Netflix, TV Time, or Trakt.")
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
                SettingsLabel("Report a Problem", symbol: SettingsViewConstants.Symbol.report, tint: .orange)
            }
            .accessibilityIdentifier(AccessibilityID.Settings.reportProblem)
            Toggle(isOn: Binding(get: { viewing.reportsOnShake }, set: { viewing.setReportsOnShake($0) })) {
                SettingsLabel("Shake to Report", symbol: SettingsViewConstants.Symbol.shake, tint: .teal)
            }
            .accessibilityIdentifier(AccessibilityID.Settings.reportOnShake)
        } header: {
            SectionTitle("Support")
        } footer: {
            Text("Reports are filed as public GitHub issues you can follow.")
                .foregroundStyle(Palette.secondaryText)
        }
    }
}

#Preview {
    let viewing = ViewingPreferences()
    Form {
        EpisodeSettingsSection(viewing: viewing)
        HistorySettingsSection {}
        SupportSettingsSection(viewing: viewing) {}
    }
}
