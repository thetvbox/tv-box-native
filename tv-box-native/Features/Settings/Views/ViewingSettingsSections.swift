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
                Label("Import Watch History", systemImage: SettingsViewConstants.importSymbol)
            }
            .accessibilityIdentifier(AccessibilityID.ImportHistory.open)
        } header: {
            SectionTitle("History")
        } footer: {
            Text("Bring in the episodes you logged in TV Time or Trakt.")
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
