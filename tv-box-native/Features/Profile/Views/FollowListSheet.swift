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
                .undoToast(data.members.library(for: user.id).undo)
                .followSaveErrorAlert(members)
        }
        .environment(\.peopleStack, PeopleStack { [path] in path.routes.append($0) })
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder private var content: some View {
        if members.phase != .loaded {
            ProgressView()
                .controlSize(.large)
        } else if people.isEmpty {
            ContentUnavailableView(
                list == .followers ? "No Followers Yet" : "Not Following Anyone",
                systemImage: PeopleViewConstants.Symbol.members,
                description: list == .followers
                    ? Text("When someone follows, they'll show up here.")
                    : Text("Follow people from Members to see what they watch.")
            )
        } else {
            List(people) { member in
                MemberRow(member: member, model: members)
            }
        }
    }
}

/// The pages pushed inside the sheet, which its own buttons push onto.
@Observable
private final class SheetPath {
    var routes: [PeopleRoute] = []
}

#Preview {
    let environment = AppEnvironment(mode: .uiTest(.watching))
    let user = AppUser.sample()
    let members = environment.data.members.directory(for: user.id)
    FollowListSheet(list: .followers, people: members.members, members: members, user: user, data: environment.data)
        .task { await members.load() }
}
