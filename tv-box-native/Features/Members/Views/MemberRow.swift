import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// One member, opening their profile: monogram, name, username, whether they follow you, and a Follow button unless it is you.
struct MemberRow: View {
    let member: Member
    let model: MembersModel

    var body: some View {
        // The link and Follow sit side by side, since iOS 18 lets a tap anywhere on a link's row press a button inside it.
        AdaptiveStack {
            NavigationLink(value: PeopleRoute.member(MemberRoute(member))) {
                person
            }
            .buttonStyle(.plain)
            .hidesNavigationLinkIndicator()
            .accessibilityIdentifier(AccessibilityID.Members.row(member.username))
            trailing
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) { swipeAction }
        .contextMenu { menu }
    }

    private var person: some View {
        HStack(spacing: Metrics.spacingSmall) {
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
        }
        .contentShape(.rect)
    }

    @ViewBuilder private var trailing: some View {
        if model.isMe(member) {
            Text("You")
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
        } else {
            // The button takes its width first, so a narrow row wraps the name rather than breaking Follow mid-word.
            FollowButton(isFollowing: model.isFollowing(member), name: member.username) { toggle() }
                .layoutPriority(1)
                .accessibilityIdentifier(AccessibilityID.Members.follow(member.username))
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
    @Previewable @State var model = PreviewSamples.directory
    List {
        ForEach(model.members) { MemberRow(member: $0, model: model) }
    }
    .task { await model.load() }
}
