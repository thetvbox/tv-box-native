import SwiftUI
import TVBoxDesignSystem

/// The privacy policy, reachable before sign-in and in Settings, covering what App Store guideline 5.1.1 asks a policy to say.
struct PrivacyPolicyView: View {
    var body: some View {
        LegalPage(navigationTitle: "Privacy Policy", title: "TV Box Privacy Policy", updated: LegalConstants.privacyPolicyLastUpdated) {
            Text("""
            TV Box is a free app for tracking the shows you watch, rating them, and seeing what the people you follow \
            are watching. It has no ads, doesn't track you across other companies' apps or websites, and never sells \
            your data. This policy explains what TV Box collects, why, who sees it, and the choices you have.
            """)
            collected
            notCollected
            howItIsUsed
            withoutAnAccount
            whoSeesIt
            providers
            keepingAndDeleting
            choices
            LegalSection("Age") {
                Text("""
                TV Box is for adults 18 and older. It doesn't knowingly collect data from anyone younger; if we learn \
                that someone under 18 has an account, we delete it.
                """)
            }
            LegalSection("Security") {
                Text("""
                Everything travels encrypted, and the database only lets each member change their own rows. \
                Passkeys and Sign in with Apple keep passwords out of TV Box altogether, and you can lock the app with \
                Face ID or Touch ID.
                """)
            }
            LegalSection("Changes") {
                Text("If what TV Box collects or how it's used changes, this page is updated and the date above changes with it.")
            }
            LegalSection("Contact") {
                Text("Questions or requests about this policy or your data: \(LegalConstants.contactLink).")
            }
        }
    }

    private var collected: some View {
        LegalSection("Information TV Box collects") {
            LegalBullet(
                "Account",
                """
                your email address, username, name, and date of birth, plus a sign-in identifier from Apple or your passkey \
                if you use either. Your date of birth confirms you're 18 or older and is never shown to anyone.
                """
            )
            LegalBullet(
                "What you add",
                """
                the shows and episodes you mark watched, your ratings, watchlist, lists, rewatches, \
                the streaming services and genres you pick, your reactions, who you follow or ask to, and who you block.
                """
            )
            LegalBullet(
                "Profile picture",
                """
                the photo, Memoji, or other image you choose, if you add one. Only the finished picture is saved, \
                without where or when the photo was taken, and it's deleted when you change it.
                """
            )
            LegalBullet(
                "Reports",
                """
                when you report a member: who, why, and anything you add. When you report a problem: what you wrote, \
                your username, your app version, and your iPhone's model and iOS version.
                """
            )
            LegalBullet(
                "Only if you turn them on",
                """
                a notification token, so TV Box can tell you when someone follows you or reacts to you, when people you follow rate or \
                finish a show, and what friends watched each week; \
                and a personal token for Siri shortcuts set up on the TV Box website.
                """
            )
            LegalBullet(
                "Age range",
                """
                where the law requires it, iOS tells TV Box your age range with your permission, through Apple's \
                Declared Age Range. TV Box only notes on your iPhone that you're an adult; the range isn't stored anywhere else.
                """
            )
        }
    }

    private var notCollected: some View {
        LegalSection("What TV Box doesn't collect") {
            Text("""
            Your location, contacts, photo library, browsing, or advertising identifier. TV Box has no analytics, \
            advertising, or tracking software in it.
            """)
            Text("""
            When you import your history or find a show with the camera, the pictures and files are read on your device and \
            never uploaded. TV Box looks up the show names it finds, and saves only the shows and episodes you confirm.
            """)
        }
    }

    private var howItIsUsed: some View {
        LegalSection("How it's used") {
            Text("""
            Only to run TV Box: keeping your library in sync between the app and the website, showing your activity to \
            the people you let see it, suggesting what to watch, sending the notifications you asked for, reviewing reports, \
            and fixing problems. Nothing is used for advertising, and nothing is sold or rented.
            """)
        }
    }

    private var withoutAnAccount: some View {
        LegalSection("Looking around without an account") {
            Text("""
            You can look at shows before you sign in. TV Box keeps nothing about you then. The app asks TMDB, Trakt, and TVmaze \
            about the shows you open or search for, and TV Box's server where they stream, as described below. Recent searches \
            stay on your device.
            """)
        }
    }

    private var whoSeesIt: some View {
        LegalSection("Who sees your activity") {
            Text("""
            Only the people you approve see what you've watched, your ratings, reactions, lists, and follows, in the app and on \
            the website. In Settings you can let anyone on TV Box see them instead.
            """)
            Text("""
            Any member can see the name you show, your username, your profile picture, and how many people you follow and are \
            followed by, and can find you by searching unless you turn that off in Settings. A picture also opens for anyone who has \
            its web address. Your last name is only for the people who can see your shows, and your email address and date of birth \
            are never shown.
            """)
            Text("""
            TV Box counts how many members watched each show in a week to list what's popular. It lists only shows at least five \
            members watched, and never says who.
            """)
            Text("Anyone you block, and anyone who blocks you, no longer sees your activity, and you no longer see theirs.")
        }
    }

    private var providers: some View {
        LegalSection("Who TV Box shares it with") {
            LegalBullet("Supabase", "hosts TV Box's database, sign-in, and server functions, so the information above is stored there.")
            LegalBullet("Google", "delivers sign-in codes to your email address through Gmail.")
            LegalBullet(
                "Apple",
                """
                handles Sign in with Apple, passkeys, notifications, and age ranges, through iOS's own sign-in and system \
                features. To keep bots out, the app also asks Apple to confirm that it's the real TV Box on a real device; \
                TV Box keeps only the answer and an identifier for that check.
                """
            )
            LegalBullet(
                "GitHub",
                """
                receives problem reports you choose to send, filed as public issues on TV Box's GitHub page with \
                your username, so leave personal details out of them.
                """
            )
            LegalBullet(
                "Trakt",
                """
                supplies IMDb and Rotten Tomatoes scores. The app sends Trakt only a show's ID, never your account, \
                name, or email, though Trakt sees your IP address, as any website does. TV Box never signs in to a \
                Trakt account, so there's nothing to disconnect.
                """
            )
            LegalBullet(
                "TMDB, TVmaze, and Movie of the Night",
                """
                supply show details, artwork, scores, air dates, and where shows stream. They receive show IDs, \
                the show names you search for or import, and your country, never your account.
                """
            )
            Text("""
            Each provider only gets what it needs to do its part, and is bound by its own terms to protect it at least \
            as well as this policy does. Information may be disclosed if the law requires it.
            """)
            .padding(.top, Metrics.spacingTiny)
        }
    }

    private var keepingAndDeleting: some View {
        LegalSection("How long it's kept") {
            Text("""
            Your information is kept while you have an account. Delete Account in Settings deletes your account and \
            everything in it right away, on the website too; copies in the database's routine backups expire shortly after. \
            Member reports are kept as long as they're needed to keep TV Box safe, and problem reports stay on GitHub \
            until you ask for them to be removed.
            """)
        }
    }

    private var choices: some View {
        LegalSection("Your choices and rights") {
            Text("""
            You can change your name, profile, and library at any time, remove anything you've added, and delete your \
            account in Settings. Turn notifications off in the Settings app whenever you like. To get a copy of your \
            data, correct it, or ask anything else about it, email \(LegalConstants.contactLink); you'll hear back \
            within 30 days. Depending on where you live, laws such as the GDPR or CCPA may give you more rights, \
            and you can use them the same way.
            """)
        }
    }
}

#Preview {
    NavigationStack {
        PrivacyPolicyView()
    }
}
