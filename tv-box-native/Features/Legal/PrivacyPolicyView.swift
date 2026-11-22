import SwiftUI
import TVBoxDesignSystem

/// Native privacy policy, reachable before sign-in as App Store review requires.
struct PrivacyPolicyView: View {
    private let contactEmail = LegalConstants.contactEmail

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
                header
                overview
                informationCollected
                howItIsUsed
                sharing
                yourData
                children
                changes
                contact
            }
            .padding(Metrics.spacingReadingInset)
        }
        .navigationTitle("Privacy Policy")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Text("TV Box Privacy Policy")
                .font(.title2.bold())
            Text("Last updated \(LegalConstants.privacyPolicyLastUpdated)")
                .font(.caption)
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private var overview: some View {
        Text("""
        TV Box is a small, invite-only app a group of friends uses to track what we're watching, rate shows, \
        and see each other's activity. It isn't a public product, isn't monetized, and doesn't run ads or trackers. \
        This page explains what data the app collects and how it's used.
        """)
    }

    private var informationCollected: some View {
        section("Information we collect") {
            bullet(
                "Account info",
                """
                    your email address, username, display name, date of birth (kept private — never shown to other members), \
                    and a sign-in identifier from Apple or a passkey if you use either to sign in.
                    """
            )
            bullet(
                "Activity you create",
                "the shows/episodes you mark watched, your ratings, your watchlist and lists, rewatch logs, and who you follow."
            )
            bullet(
                "Optional profile details",
                """
                    the streaming services and genres you tell us you like, \
                    used only to personalize what the app shows you.
                    """
            )
            bullet(
                "Device info, only if you opt in",
                """
                    a push notification token (to send you an activity alert) and, if you set up Siri shortcuts \
                    on the TV Box website, a personal access token stored on that device \
                    so Siri can log an episode or ask what to watch next on your behalf.
                    """
            )
        }
    }

    private var howItIsUsed: some View {
        section("How it's used") {
            Text("""
            Solely to run the app's own features for the group: showing your activity to people you're connected with, \
            sending you a notification when someone follows you or rates a show, personalizing recommendations, \
            and letting Siri act on your behalf if you turn that on. Nothing here is used for advertising, and nothing is sold.
            """)
        }
    }

    private var sharing: some View {
        section("Who we share it with") {
            bullet(
                "Supabase",
                "hosts the app's database, authentication, and backend functions — all of the data above lives there."
            )
            bullet(
                "TMDB, OMDb, and TVmaze",
                """
                    supply show/episode metadata, posters, and ratings. The app sends them show search queries and IDs, \
                    not your personal account data.
                    """
            )
            bullet(
                "Apple",
                "is involved only if you choose to sign in with Sign in with Apple or a passkey, through Apple's standard sign-in flow."
            )
            bullet(
                "GitHub",
                """
                    receives a problem report only when you send one from Settings: what you wrote, your username, \
                    the screen you were on, and your app version and device, filed as an issue the app's developer reads.
                    """
            )
            Text("We don't share your data with advertisers, data brokers, or anyone outside of running the app itself.")
                .padding(.top, Metrics.spacingTiny)
        }
    }

    private var yourData: some View {
        section("Your data") {
            Text("""
            You can remove individual ratings, watch history, or list entries from within the app at any time. \
            To delete your account and all associated data entirely, choose Delete Account in Settings, \
            or email [\(contactEmail)](mailto:\(contactEmail)).
            """)
        }
    }

    private var children: some View {
        section("Children") {
            Text("""
            TV Box is shared privately with a known group of adults and isn't directed at or knowingly used by children. \
            Signing up requires confirming you're old enough to use the app.
            """)
        }
    }

    private var changes: some View {
        section("Changes") {
            Text("If what's collected or how it's used changes meaningfully, this page will be updated and the date above will change.")
        }
    }

    private var contact: some View {
        section("Contact") {
            Text("Questions about this policy or your data: [\(contactEmail)](mailto:\(contactEmail)).")
        }
    }

    private func section(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            Text(title)
                .font(.headline)
            content()
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private func bullet(_ title: LocalizedStringKey, _ body: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: Metrics.spacingBullet) {
            Text(LegalConstants.bulletGlyph)
            Text("\(Text(title).foregroundStyle(.primary).fontWeight(.medium)): \(Text(body))")
        }
    }
}

#Preview {
    NavigationStack {
        PrivacyPolicyView()
    }
}
