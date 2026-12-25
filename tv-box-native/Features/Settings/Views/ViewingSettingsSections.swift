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

/// Year in Review, here all year round, and Import Watch History, which opens its own sheet, as setup flows in the Settings app do.
struct HistorySettingsSection: View {
    /// The year Year in Review opens on; nil, and no row, before anything dated is tracked.
    let reviewYear: Int?
    let onReview: () -> Void
    let onImport: () -> Void

    var body: some View {
        Section {
            if let reviewYear {
                Button(action: onReview) {
                    LabeledContent {
                        Text(reviewYear, format: .number.grouping(.never))
                            .foregroundStyle(Palette.secondaryText)
                    } label: {
                        SettingsLabel("Year in Review", symbol: SettingsViewConstants.Symbol.yearInReview, tint: .red)
                    }
                }
                .accessibilityIdentifier(AccessibilityID.Settings.yearInReview)
            }
            Button(action: onImport) {
                SettingsLabel("Import Watch History", symbol: SettingsViewConstants.Symbol.importHistory, tint: .blue)
            }
            .accessibilityIdentifier(AccessibilityID.ImportHistory.open)
        } header: {
            SectionTitle("History")
        } footer: {
            Text("Import from a photo of a poster, a screenshot, a list, or an export from Netflix, TV Time, or Trakt.")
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
        HistorySettingsSection(reviewYear: 2026, onReview: {}, onImport: {})
        SupportSettingsSection(viewing: viewing) {}
    }
}
