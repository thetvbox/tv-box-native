import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// Someone's followers or the people they follow, pushed onto the profile like Threads' follower lists; each row opens their profile.
struct FollowListPage: View {
    let list: FollowList
    let people: [Member]
    let members: MembersModel
    /// Everyone listed since the page opened, so unfollowing someone here leaves their row to follow them back.
    @State private var shown: [UUID] = []

    var body: some View {
        content
            .navigationTitle(list == .followers ? "Followers" : "Following")
            .readableContentWidth()
            .navigationBarTitleDisplayMode(.large)
            .accessibilityIdentifier(AccessibilityID.Profile.followList)
            .task { await members.load() }
            .onChange(of: people.map(\.id), initial: true) { _, ids in
                shown += ids.filter { !shown.contains($0) }
            }
            .followSaveErrorAlert(members)
    }

    @ViewBuilder private var content: some View {
        if members.phase == .failed {
            LoadFailureView(title: "Couldn't Load Members", message: members.loadError, retryID: AccessibilityID.Profile.retryFollowList) {
                await members.load()
            }
        } else if members.phase != .loaded {
            LoadingIndicator()
        } else if listed.isEmpty {
            ContentUnavailableView(
                list == .followers ? "No Followers Yet" : "Not Following Anyone",
                systemImage: PeopleViewConstants.Symbol.noFollows,
                description: list == .followers
                    ? Text("When someone follows, they'll show up here.")
                    : Text("Follow people from Members to see what they watch.")
            )
        } else {
            List(listed) { member in
                MemberRow(member: member, model: members)
                    .solidListRow()
            }
        }
    }

    /// Everyone listed since the page opened, in the order they first appeared.
    private var listed: [Member] {
        shown.isEmpty ? people : members.people(shown)
    }
}

#Preview {
    let environment = PreviewSamples.environment()
    let members = environment.data.members.directory(for: PreviewSamples.user.id)
    NavigationStack {
        FollowListPage(list: .followers, people: members.members, members: members)
    }
    .task { await members.load() }
}
