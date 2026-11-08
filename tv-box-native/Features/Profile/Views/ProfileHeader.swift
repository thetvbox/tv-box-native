import SwiftUI
import TVBoxCore
import TVBoxDesignSystem

/// The top of Profile, like the App Store's account page: a large monogram, the member's name and username, and their follows.
struct ProfileHeader: View {
    let user: AppUser
    let followerCount: Int
    let followingCount: Int
    let onFollowers: () -> Void
    let onFollowing: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: Metrics.spacingSmall) {
            Monogram(name: PersonName(user), size: PeopleViewConstants.headerMonogramSize, textStyle: .largeTitle)
            VStack(spacing: Metrics.spacingTiny) {
                Text(PersonName(user).full)
                    .font(.title2.weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: "@\(user.username)")
                    .foregroundStyle(Palette.secondaryText)
            }
            .multilineTextAlignment(.center)
            .accessibilityElement(children: .combine)
            let counts = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: Metrics.spacingTiny))
                : AnyLayout(HStackLayout(spacing: Metrics.spacingLarge))
            counts {
                count(followerCount, label: "^[\(followerCount) Follower](inflect: true)", action: onFollowers)
                    .accessibilityIdentifier(AccessibilityID.Profile.followers)
                count(followingCount, label: "\(followingCount) Following", action: onFollowing)
                    .accessibilityIdentifier(AccessibilityID.Profile.following)
            }
            .font(.subheadline.weight(.semibold))
        }
        .frame(maxWidth: .infinity)
    }

    private func count(_ value: Int, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .contentTransition(.numericText(value: Double(value)))
                .frame(minHeight: Metrics.minimumTapTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .foregroundStyle(Palette.accent)
    }
}

#Preview {
    List {
        ProfileHeader(user: AppUser.sample(), followerCount: 3, followingCount: 1, onFollowers: {}, onFollowing: {})
    }
}
