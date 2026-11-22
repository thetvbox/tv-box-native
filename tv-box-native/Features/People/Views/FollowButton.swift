import SwiftUI
import TVBoxDesignSystem

/// Follow, or Following once followed: a filled capsule, like the App Store's Get button, that turns quiet with a tap of feedback.
struct FollowButton: View {
    let isFollowing: Bool
    let name: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(isFollowing ? "Following" : "Follow", systemImage: isFollowing ? symbolFollowing : symbolFollow)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isFollowing ? Palette.secondaryFillLabel : Palette.prominentFillLabel)
                .contentTransition(.symbolEffect(.replace))
        }
        // Filled, not glass: Liquid Glass belongs to the bars and floating controls, and a solid fill keeps the label's contrast in a row.
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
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
