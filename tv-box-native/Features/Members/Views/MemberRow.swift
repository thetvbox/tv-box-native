import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// One member, opening their profile: monogram, name, username, whether they follow you, and a Follow button unless it is you.
struct MemberRow: View {
    let member: Member
    let model: MembersModel

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationLink(value: PeopleRoute.member(MemberRoute(member))) {
            content
        }
        .accessibilityIdentifier(AccessibilityID.Members.row(member.username))
        .swipeActions(edge: .trailing, allowsFullSwipe: true) { swipeAction }
        .contextMenu { menu }
    }

    private var content: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Metrics.spacingSmall))
            : AnyLayout(HStackLayout(spacing: Metrics.spacingSmall))
        return layout {
            Monogram(name: PersonName(member), size: PeopleViewConstants.rowMonogramSize, textStyle: .subheadline)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(PersonName(member).full)
                    .font(.body.weight(.semibold))
                detail
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            if model.isMe(member) {
                Text("You")
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
            } else {
                FollowButton(isFollowing: model.isFollowing(member), name: member.username) { toggle() }
                    .accessibilityIdentifier(AccessibilityID.Members.follow(member.username))
            }
        }
    }

    private var detail: Text {
        let handle = Text(verbatim: "@\(member.username)")
        return model.followsYou(member) ? Text("\(handle) · Follows you") : handle
    }

    @ViewBuilder private var swipeAction: some View {
        if !model.isMe(member) {
            if model.isFollowing(member) {
                Button("Unfollow", systemImage: PeopleViewConstants.Symbol.unfollow, role: .destructive) { toggle() }
            } else {
                Button("Follow", systemImage: PeopleViewConstants.Symbol.follow) { toggle() }
                    .tint(Palette.prominentFill)
            }
        }
    }

    @ViewBuilder private var menu: some View {
        if !model.isMe(member) {
            if model.isFollowing(member) {
                Button("Unfollow @\(member.username)", systemImage: PeopleViewConstants.Symbol.unfollow, role: .destructive) { toggle() }
            } else {
                Button("Follow @\(member.username)", systemImage: PeopleViewConstants.Symbol.follow) { toggle() }
            }
        }
    }

    private func toggle() {
        Task {
            if model.isFollowing(member) {
                await model.unfollow(member)
            } else {
                await model.follow(member)
            }
        }
    }
}

#Preview {
    @Previewable @State var model = AppEnvironment(mode: .uiTest(.watching)).data.members.directory(for: AppUser.sample().id)
    List {
        ForEach(model.members) { MemberRow(member: $0, model: model) }
    }
    .task { await model.load() }
}
