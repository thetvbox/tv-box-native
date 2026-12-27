import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// Follow, Follow Back, Requested, or Following: a filled capsule, like the App Store's Get button, that turns quiet once tapped.
struct FollowButton: View {
    let state: FollowState
    let followsYou: Bool
    let name: String
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: action) {
            Group {
                // At the largest text sizes the word takes all the room there is.
                if typeSize.isAccessibilitySize {
                    Text(title)
                } else {
                    Label(title, systemImage: symbol).labelStyle(CloseLabelStyle())
                }
            }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isQuiet ? Palette.secondaryFillLabel : Palette.prominentFillLabel)
                .contentTransition(.symbolEffect(.replace))
        }
        // Filled, as buttons in rows are; glass is for bars and floating controls.
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .tint(isQuiet ? Palette.secondaryFill : Palette.prominentFill)
        .accessibilityLabel(spoken)
        .accessibilityHint(hint)
        .sensoryFeedback(.selection, trigger: state)
    }

    private var isQuiet: Bool { state != .none }

    private var title: LocalizedStringKey {
        switch state {
        case .none where followsYou: "Follow Back"
        case .none: "Follow"
        case .requested: "Requested"
        case .following: "Following"
        }
    }

    private var symbol: String {
        switch state {
        case .none: PeopleViewConstants.Symbol.follow
        case .requested: PeopleViewConstants.Symbol.requested
        case .following: PeopleViewConstants.Symbol.following
        }
    }

    private var spoken: Text {
        switch state {
        case .none where followsYou: Text("Follow \(name) back")
        case .none: Text("Follow \(name)")
        case .requested: Text("Requested to follow \(name)")
        case .following: Text("Following \(name)")
        }
    }

    private var hint: Text {
        switch state {
        case .none: Text(verbatim: "")
        case .requested: Text("Takes your request back")
        case .following: Text("Unfollows")
        }
    }
}

/// A symbol close beside its words, which a list's own label style would spread apart.
private struct CloseLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Metrics.spacingBullet) {
            configuration.icon
            configuration.title
        }
    }
}

/// The Follow button for one member: follows or asks, takes a request back, and unfollows, checking first with someone private.
struct FollowControl: View {
    let member: Member
    let directory: MembersModel
    /// Runs once a change has been saved or put back.
    var onChange: () async -> Void = {}
    // periphery:ignore - read through its binding
    @State private var leaving: Member?

    var body: some View {
        FollowButton(state: directory.state(of: member), followsYou: directory.followsYou(member), name: member.username, action: change)
            .confirmsUnfollow($leaving, unfollow: unfollow)
    }

    private func change() {
        switch directory.state(of: member) {
        case .none:
            Task {
                await directory.follow(member)
                await onChange()
            }
        case .requested:
            Task { await directory.takeBackRequest(to: member) }
        case .following:
            $leaving.leave(member, unfollow: unfollow)
        }
    }

    private func unfollow(_ member: Member) async {
        await directory.unfollow(member)
        await onChange()
    }
}

extension Binding<Member?> {
    /// Unfollows someone open to anyone at once, as an undo can bring them back, and asks first about anyone who'd have to be asked again.
    func leave(_ member: Member, unfollow: @escaping (Member) async -> Void) {
        if member.isOpen {
            Task { await unfollow(member) }
        } else {
            wrappedValue = member
        }
    }
}

extension View {
    /// Checks before unfollowing someone private, since following them again takes another request.
    func confirmsUnfollow(_ leaving: Binding<Member?>, unfollow: @escaping (Member) async -> Void) -> some View {
        let name = leaving.wrappedValue?.username ?? ""
        let isShown = Binding(get: { leaving.wrappedValue != nil }, set: { shown in if !shown { leaving.wrappedValue = nil } })
        return confirmationDialog(
            Text("Unfollow @\(name)?"), isPresented: isShown, titleVisibility: .visible, presenting: leaving.wrappedValue
        ) { member in
            Button("Unfollow", role: .destructive) { Task { await unfollow(member) } }
                .accessibilityIdentifier(AccessibilityID.Members.confirmUnfollow)
        } message: { _ in
            Text("You'll have to ask again to see what they watch.")
        }
    }
}

#Preview {
    VStack {
        ForEach([FollowState.none, .requested, .following], id: \.self) { state in
            FollowButton(state: state, followsYou: false, name: "ada") {}
        }
        FollowButton(state: .none, followsYou: true, name: "ada") {}
    }
}
