import SwiftUI
import TVBoxCore
import TVBoxDesignSystem

/// The top of a profile: a picture, which its owner can change, the name and username, and follow counts that open their lists.
struct ProfileHeader: View {
    let name: PersonName
    let username: String
    let followerCount: Int
    let followingCount: Int
    let member: MemberRoute
    /// The signed-in member, on their own profile.
    var owner: AppUser?
    /// Off for someone whose lists are closed to the member, whose counts are only numbers.
    var opensLists = true

    var body: some View {
        VStack(spacing: Metrics.spacingSmall) {
            if let owner {
                OwnPicture(user: owner, size: PeopleViewConstants.headerMonogramSize)
            } else {
                Monogram(name: name, size: PeopleViewConstants.headerMonogramSize)
            }
            VStack(spacing: Metrics.spacingTiny) {
                Text(name.full)
                    .font(.title.weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: "@\(username)")
                    .textRole(.rowDetail)
            }
            .multilineTextAlignment(.center)
            .accessibilityElement(children: .combine)
            AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall), accessible: VStackLayout(spacing: Metrics.spacingXSmall)) {
                counter(.followers) {
                    count(followerCount, label: followerCount == 1 ? "Follower" : "Followers")
                }
                .accessibilityLabel(Text("^[\(followerCount) Follower](inflect: true)"))
                .accessibilityIdentifier(AccessibilityID.Profile.followers)
                counter(.following) {
                    count(followingCount, label: "Following")
                }
                .accessibilityLabel(Text("\(followingCount) Following"))
                .accessibilityIdentifier(AccessibilityID.Profile.following)
            }
            .buttonStyle(.chip)
        }
        .frame(maxWidth: .infinity)
    }

    /// A count that opens its list, or on a closed profile only says how many.
    @ViewBuilder private func counter(_ list: FollowList, @ViewBuilder label: () -> some View) -> some View {
        if opensLists {
            NavigationLink(value: PeopleRoute.follows(member, list), label: label)
        } else {
            label()
                .font(.subheadline)
                .padding(.horizontal, Metrics.spacingXSmall)
                .frame(minHeight: Metrics.minimumTapTarget)
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isStaticText)
        }
    }

    /// The number in bold before what it counts, like a follower count on Threads.
    private func count(_ value: Int, label: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Metrics.spacingTiny) {
            Text(value, format: .number)
                .fontWeight(.bold)
                .contentTransition(.numericText(value: Double(value)))
            Text(label)
                .fontWeight(.regular)
                .foregroundStyle(Palette.secondaryText)
        }
    }
}

#Preview {
    NavigationStack {
        List {
            let user = PreviewSamples.user
            ProfileHeader(
                name: PersonName(user), username: user.username, followerCount: 3, followingCount: 1,
                member: MemberRoute(id: user.id, username: user.username)
            )
        }
    }
}
