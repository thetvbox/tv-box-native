import SwiftUI
import TVBoxCore
import TVBoxDesignSystem

/// The top of a profile, like the App Store's account page: a large monogram, the member's name and username, and their follows.
struct ProfileHeader: View {
    let name: PersonName
    let username: String
    let followerCount: Int
    let followingCount: Int
    let onFollowers: () -> Void
    let onFollowing: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: Metrics.spacingSmall) {
            Monogram(name: name, size: PeopleViewConstants.headerMonogramSize, textStyle: .largeTitle)
            VStack(spacing: Metrics.spacingTiny) {
                Text(name.full)
                    .font(.title2.weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: "@\(username)")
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
        let user = AppUser.sample()
        ProfileHeader(
            name: PersonName(user), username: user.username, followerCount: 3, followingCount: 1, onFollowers: {}, onFollowing: {}
        )
    }
}
