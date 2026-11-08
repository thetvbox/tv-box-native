import SwiftUI
import TVBoxDesignSystem

/// Follow, or Following once followed: a prominent glass button that turns quiet, its symbol swapping with a tap of feedback.
struct FollowButton: View {
    let isFollowing: Bool
    let name: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(isFollowing ? "Following" : "Follow", systemImage: isFollowing ? symbolFollowing : symbolFollow)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isFollowing ? Palette.secondaryFillLabel : .white)
                .contentTransition(.symbolEffect(.replace))
        }
        // A solid tint, like the app's other glass buttons, so the label keeps its contrast on any background.
        .buttonStyle(.glassProminent)
        .tint(isFollowing ? Palette.secondaryFill : Palette.prominentFill)
        .accessibilityLabel(isFollowing ? Text("Following \(name)") : Text("Follow \(name)"))
        .accessibilityHint(isFollowing ? Text("Unfollows") : Text(""))
        .sensoryFeedback(.selection, trigger: isFollowing)
    }

    private var symbolFollow: String { PeopleViewConstants.Symbol.follow }
    private var symbolFollowing: String { PeopleViewConstants.Symbol.following }
}

#Preview {
    VStack {
        FollowButton(isFollowing: false, name: "ada") {}
        FollowButton(isFollowing: true, name: "ada") {}
    }
}
