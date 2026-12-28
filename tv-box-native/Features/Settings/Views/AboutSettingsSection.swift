import SwiftUI
import TVBoxDesignSystem

/// What's new, who made it with what, the terms and privacy policy, ways to rate it and write to the developer, and the version.
struct AboutSettingsSection: View {
    var body: some View {
        Section {
            NavigationLink {
                WhatsNewView()
            } label: {
                SettingsLabel("What's New", symbol: SettingsViewConstants.Symbol.whatsNew, tint: .purple)
            }
            .accessibilityIdentifier(AccessibilityID.Settings.whatsNew)
            NavigationLink {
                CreditsView()
            } label: {
                SettingsLabel("Credits", symbol: SettingsViewConstants.Symbol.credits, tint: .orange)
            }
            .accessibilityIdentifier(AccessibilityID.Settings.credits)
            NavigationLink {
                TermsOfUseView()
            } label: {
                SettingsLabel("Terms of Use", symbol: SettingsViewConstants.Symbol.terms, tint: .gray)
            }
            .accessibilityIdentifier(AccessibilityID.Settings.terms)
            NavigationLink {
                PrivacyPolicyView()
            } label: {
                SettingsLabel("Privacy Policy", symbol: SettingsViewConstants.Symbol.privacy, tint: .blue)
            }
            .accessibilityIdentifier(AccessibilityID.Settings.privacy)
            if let review = LegalConstants.reviewURL {
                Link(destination: review) {
                    SettingsLabel("Rate TV Box", symbol: SettingsViewConstants.Symbol.rate, tint: .indigo)
                }
                .accessibilityIdentifier(AccessibilityID.Settings.rate)
            }
            if let contact = LegalConstants.contactURL {
                Link(destination: contact) {
                    SettingsLabel("Contact the Developer", symbol: SettingsViewConstants.Symbol.contact, tint: .teal)
                }
                .accessibilityIdentifier(AccessibilityID.Settings.contact)
            }
            LabeledContent {
                Text(verbatim: AppVersion.current)
            } label: {
                SettingsLabel("Version", symbol: SettingsViewConstants.Symbol.version, tint: .gray)
            }
        } header: {
            SectionTitle("About")
        }
    }
}

#Preview {
    NavigationStack {
        Form { AboutSettingsSection() }
    }
}
