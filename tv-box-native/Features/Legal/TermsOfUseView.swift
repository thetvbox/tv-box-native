import SwiftUI
import TVBoxDesignSystem

/// The terms of use: who can use TV Box, its zero-tolerance rules, and how reports are handled, as App Store guideline 1.2 asks.
struct TermsOfUseView: View {
    var body: some View {
        LegalPage(navigationTitle: "Terms of Use", title: "TV Box Terms of Use", updated: LegalConstants.termsLastUpdated) {
            Text("""
            These terms are an agreement between you and TV Box's developer. By creating an account or using TV Box, \
            in the app or on the website, you agree to them and to the Privacy Policy. If you don't agree, please don't use TV Box.
            """)
            LegalSection("Who can use TV Box") {
                Text("""
                You must be 18 or older. Use your own account, give accurate details when you sign up, and keep your \
                sign-in to yourself; you're responsible for what happens on your account.
                """)
            }
            rules
            LegalSection("Reporting and blocking") {
                Text("""
                Report anyone who breaks these rules from the menu on their profile, and block anyone you don't want to \
                see. Every report is reviewed within 24 hours. Content that breaks these terms is removed, and members \
                who post it are suspended or removed from TV Box.
                """)
            }
            LegalSection("Your content") {
                Text("""
                What you add stays yours. You let TV Box store it and show it to the members you let see it, in the app and on \
                the website, for as long as it's on your account. You can remove it or delete your account at any time.
                """)
            }
            thirdParties
            apple
            LegalSection("No warranty") {
                Text("""
                TV Box is free and provided as is, without warranties of any kind. Show details, air dates, scores, and \
                where shows stream come from other services and may be wrong or out of date. To the extent the law allows, \
                TV Box's developer isn't liable for any indirect or consequential loss from using it.
                """)
            }
            LegalSection("Ending your use") {
                Text("""
                You can stop using TV Box and delete your account in Settings whenever you like. TV Box's developer may \
                suspend or close accounts that break these terms, and may change or stop TV Box.
                """)
            }
            LegalSection("Changes") {
                Text("""
                If these terms change, this page is updated and the date above changes with it; using TV Box afterwards \
                means you accept them.
                """)
            }
            LegalSection("Contact") {
                Text("Questions about these terms, or to report something urgent: \(LegalConstants.contactLink).")
            }
        }
    }

    private var rules: some View {
        LegalSection("Community rules") {
            Text("""
            TV Box has zero tolerance for objectionable content and abusive members. In your name, username, \
            profile picture, lists, and anything else you add, don't:
            """)
            LegalBullet("Harass", "bully, threaten, or intimidate anyone.")
            LegalBullet("Hate", "attack people for who they are, or use slurs.")
            LegalBullet("Be explicit", "post sexual, violent, or otherwise offensive content.")
            LegalBullet("Mislead", "impersonate someone, spam, or run fake accounts.")
            LegalBullet("Break the law", "or infringe anyone else's rights.")
        }
    }

    private var thirdParties: some View {
        LegalSection("Other services and trademarks") {
            Text("""
            Show details and artwork come from TMDB, and other details from Trakt, TVmaze, JustWatch, and Movie of the \
            Night. TV Box isn't endorsed or certified by any of them. Show names, artwork, and the names and logos of \
            streaming services, IMDb, and Rotten Tomatoes belong to their owners and appear only to identify them. \
            Links that open another service are governed by that service's own terms.
            """)
        }
    }

    private var apple: some View {
        LegalSection("Apple") {
            Text("""
            Apple's Licensed Application End User License Agreement also applies to TV Box. These terms are between you \
            and TV Box's developer, not Apple. Apple isn't responsible for TV Box, its content, support, or any claim \
            about it, and Apple and its subsidiaries are third-party beneficiaries of these terms who may enforce them.
            """)
        }
    }
}

#Preview {
    NavigationStack {
        TermsOfUseView()
    }
}
