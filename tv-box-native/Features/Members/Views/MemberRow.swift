import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// One member, opening their profile: monogram, name, username, whether they follow you, and a Follow button unless it is you.
struct MemberRow: View {
    let member: Member
    let model: MembersModel
    /// On the member's own list of followers, where each can be removed.
    var canRemove = false
    // periphery:ignore - read through its binding
    @State private var leaving: Member?
    @State private var removing = false

    var body: some View {
        // The link and Follow sit side by side, each pressed on its own.
        AdaptiveStack {
            NavigationLink(value: PeopleRoute.member(MemberRoute(member))) {
                person
            }
            .buttonStyle(.plain)
            .hidesNavigationLinkIndicator()
            .accessibilityIdentifier(AccessibilityID.Members.row(member.username))
            trailing
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            if !model.isMe(member) { followAction(named: false) }
        }
        .contextMenu {
            if !model.isMe(member) {
                followAction(named: true)
                if canRemove {
                    Button("Remove @\(member.username)…", systemImage: PeopleViewConstants.Symbol.unfollow, role: .destructive) {
                        removing = true
                    }
                }
            }
        }
        .confirmsUnfollow($leaving) { await model.unfollow($0) }
        .confirmationDialog(Text("Remove @\(member.username)?"), isPresented: $removing, titleVisibility: .visible) {
            Button("Remove Follower", role: .destructive) { Task { await model.removeFollower(member) } }
                .accessibilityIdentifier(AccessibilityID.Members.confirmRemove)
        } message: {
            Text("They'll stop seeing what you watch, and won't be told.")
        }
    }

    private var person: some View {
        PersonLabel(member: member, detail: detail)
            .contentShape(.rect)
    }

    @ViewBuilder private var trailing: some View {
        if model.isMe(member) {
            Text("You")
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
        } else {
            // The button takes its width first, so a narrow row wraps the name rather than breaking Follow mid-word.
            FollowControl(member: member, directory: model)
                .layoutPriority(1)
                .accessibilityIdentifier(AccessibilityID.Members.follow(member.username))
        }
    }

    /// Their username, and that they follow you unless the button already says so with Follow Back.
    private var detail: Text {
        let handle = Text(verbatim: "@\(member.username)")
        return model.followsYou(member) && model.state(of: member) != .none ? Text("\(handle) · Follows you") : handle
    }

    /// The same choice as the button's, in the row's swipe and, with their name, its long press.
    @ViewBuilder private func followAction(named: Bool) -> some View {
        switch model.state(of: member) {
        case .none:
            Button(named ? "Follow @\(member.username)" : "Follow", systemImage: PeopleViewConstants.Symbol.follow) {
                Task { await model.follow(member) }
            }
            .tint(named ? nil : Palette.prominentFill)
        case .requested:
            Button("Take Back Request", systemImage: PeopleViewConstants.Symbol.unfollow, role: named ? .destructive : nil) {
                Task { await model.takeBackRequest(to: member) }
            }
            .tint(named ? nil : Palette.mutedActionFill)
        case .following:
            // Not destructive in the swipe, which would slide the row away before the question it asks.
            Button(
                named ? "Unfollow @\(member.username)" : "Unfollow", systemImage: PeopleViewConstants.Symbol.unfollow,
                role: named ? .destructive : nil
            ) {
                $leaving.leave(member) { await model.unfollow($0) }
            }
            .tint(named ? nil : Palette.mutedActionFill)
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.directory
    List {
        ForEach(model.members) { MemberRow(member: $0, model: model) }
    }
    .task { await model.load() }
}
