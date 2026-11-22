import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// Someone's followers or the people they follow, in a sheet like the follow lists of Photos' shared albums; each opens their profile.
struct FollowListSheet: View {
    let list: FollowList
    let people: [Member]
    let members: MembersModel
    let user: AppUser
    let data: DataServices
    @State private var path = SheetPath()
    /// Everyone listed since the sheet opened, so unfollowing someone here leaves their row to follow them back.
    @State private var shown: [UUID] = []
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var sheet = path
        NavigationStack(path: $sheet.routes) {
            content
                .navigationTitle(list == .followers ? "Followers" : "Following")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
                .peopleDestinations(user: user, data: data)
                .task { await members.load() }
                .onChange(of: people.map(\.id), initial: true) { _, ids in
                    shown += ids.filter { !shown.contains($0) }
                }
                .undoToast(data.members.library(for: user.id).undo)
                .followSaveErrorAlert(members)
        }
        .environment(\.peopleStack, PeopleStack { [path] in path.routes.append($0) })
        .presentationDetents([.medium, .large])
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
                systemImage: PeopleViewConstants.Symbol.members,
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
}

extension FollowListSheet {
    /// Everyone listed since the sheet opened, in the order they first appeared.
    fileprivate var listed: [Member] {
        shown.isEmpty ? people : members.people(shown)
    }
}

/// The pages pushed inside the sheet, which its own buttons push onto.
@Observable
private final class SheetPath {
    var routes: [PeopleRoute] = []
}

#Preview {
    let environment = PreviewSamples.environment()
    let user = PreviewSamples.user
    let members = environment.data.members.directory(for: user.id)
    FollowListSheet(list: .followers, people: members.members, members: members, user: user, data: environment.data)
        .task { await members.load() }
}
