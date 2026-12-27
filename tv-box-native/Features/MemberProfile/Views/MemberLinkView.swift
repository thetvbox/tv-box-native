import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxSocial

/// Someone a shared link, a code, or a push names only by username: found first, then their profile.
struct MemberLinkView: View {
    let username: String
    let user: AppUser
    let data: DataServices
    @State private var card: MemberCardModel

    init(username: String, user: AppUser, data: DataServices) {
        self.username = username
        self.user = user
        self.data = data
        _card = State(initialValue: data.members.card(of: username, viewer: user.id))
    }

    var body: some View {
        if let member = card.member {
            MemberProfileView(route: MemberRoute(member), user: user, data: data)
        } else {
            Group {
                if card.isMissing {
                    NoOneFound(username: username)
                } else if card.phase == .failed {
                    LoadFailureView(
                        title: "Couldn't Load This Profile", message: card.errorMessage, retryID: AccessibilityID.MemberProfile.retry
                    ) {
                        await card.load()
                    }
                } else {
                    LoadingIndicator()
                }
            }
            .fittingNavigationTitle(Text(verbatim: "@\(username)"))
            .task { await card.load() }
        }
    }
}

#Preview {
    NavigationStack {
        MemberLinkView(username: "ada", user: PreviewSamples.user, data: PreviewSamples.environment().data)
    }
}
