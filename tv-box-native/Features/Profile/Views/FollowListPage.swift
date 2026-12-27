import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// Someone's followers or the people they follow, pushed onto the profile like Threads' follower lists; each row opens their profile.
struct FollowListPage: View {
    let list: FollowList
    let isYou: Bool
    let directory: MembersModel
    @State private var model: FollowListModel

    init(list: FollowList, isYou: Bool, directory: MembersModel, model: @autoclosure () -> FollowListModel) {
        self.list = list
        self.isYou = isYou
        self.directory = directory
        _model = State(initialValue: model())
    }

    var body: some View {
        content
            .navigationTitle(list == .followers ? "Followers" : "Following")
            .readableContentWidth()
            .navigationBarTitleDisplayMode(.large)
            .task { await model.load() }
    }

    private var content: some View {
        let failure = LoadFailureView(
            title: "Couldn't Load This List", message: model.errorMessage, retryID: AccessibilityID.Profile.retryFollowList
        ) {
            await model.load()
        }
        return PhasedContent(phase: model.phase, failure: failure) {
            if model.people.isEmpty {
                EmptyState(
                    list == .followers ? "No Followers Yet" : "Not Following Anyone",
                    systemImage: PeopleViewConstants.Symbol.noFollows,
                    description: list == .followers
                        ? Text("When someone follows, they'll show up here.")
                        : isYou ? Text("Find people to see what they watch.") : Text("When they follow someone, they'll show up here.")
                )
            } else {
                List(model.people) { member in
                    MemberRow(member: member, model: directory, canRemove: isYou && list == .followers)
                }
                .pullToRefresh { await model.refresh() }
                .motionSensitiveAnimation(.snappy, value: model.people.map(\.id))
            }
        }
    }
}

#Preview {
    let members = PreviewSamples.members
    let user = PreviewSamples.user
    NavigationStack {
        FollowListPage(
            list: .followers, isYou: true, directory: members.directory(for: user.id),
            model: members.followList(.followers, of: user.id, viewer: user.id)
        )
    }
}
