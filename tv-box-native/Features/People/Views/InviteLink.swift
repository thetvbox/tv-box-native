import SwiftUI
import TVBoxCore
import TVBoxData

/// Sends the member's own profile link through the share sheet; it opens their profile in the app, or on the website without it.
struct InviteLink<Content: View>: View {
    let user: AppUser
    @ViewBuilder let label: Content

    var body: some View {
        if let link = WebLink.profile(user.username) {
            ShareLink(
                item: link,
                subject: Text("Follow me on TV Box"),
                message: Text("Follow me on TV Box to see what I'm watching. I'm @\(user.username).")
            ) { label }
            .accessibilityIdentifier(AccessibilityID.Members.invite)
        }
    }
}

#Preview {
    InviteLink(user: PreviewSamples.user) {
        Label("Invite Friends", systemImage: PeopleViewConstants.Symbol.invite)
    }
}
