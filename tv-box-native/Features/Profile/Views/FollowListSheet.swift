import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// The member's followers or the people they follow, in a sheet like the follow lists of Photos' shared albums.
struct FollowListSheet: View {
    let list: FollowList
    let model: MembersModel
    let undo: UndoSlot
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(list == .followers ? "Followers" : "Following")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
                .task { await model.load() }
                .undoToast(undo)
        }
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder private var content: some View {
        let people = list == .followers ? model.followers : model.following
        if model.phase != .loaded {
            ProgressView()
                .controlSize(.large)
        } else if people.isEmpty {
            ContentUnavailableView(
                list == .followers ? "No Followers Yet" : "Not Following Anyone",
                systemImage: PeopleViewConstants.Symbol.members,
                description: list == .followers
                    ? Text("When someone follows you, they'll show up here.")
                    : Text("Follow people from Members to see what they watch.")
            )
        } else {
            List(people) { member in
                MemberRow(member: member, model: model)
            }
        }
    }
}
