import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// The top of a profile: a monogram, the name and username, follow counts that open their lists, and how much was watched.
struct ProfileHeader: View {
    let name: PersonName
    let username: String
    let followerCount: Int
    let followingCount: Int
    let member: MemberRoute
    let stats: ProfileStats

    var body: some View {
        VStack(spacing: Metrics.spacingSmall) {
            Monogram(name: name, size: PeopleViewConstants.headerMonogramSize, textStyle: .largeTitle)
                .shadow(
                    color: Palette.accent.opacity(ProfileViewConstants.avatarGlowOpacity),
                    radius: ProfileViewConstants.avatarGlowRadius
                )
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
                NavigationLink(value: PeopleRoute.follows(member, .followers)) {
                    count(followerCount, label: followerCount == 1 ? "Follower" : "Followers")
                }
                .accessibilityLabel(Text("^[\(followerCount) Follower](inflect: true)"))
                .accessibilityIdentifier(AccessibilityID.Profile.followers)
                NavigationLink(value: PeopleRoute.follows(member, .following)) {
                    count(followingCount, label: "Following")
                }
                .accessibilityLabel(Text("\(followingCount) Following"))
                .accessibilityIdentifier(AccessibilityID.Profile.following)
            }
            .buttonStyle(.chip)
            // A new member has nothing to total yet, and "0 episodes" would read as a scold.
            if stats.episodesWatched > 0 {
                WatchTotals(episodes: stats.episodesWatched, hours: stats.hoursWatched)
                    .padding(.top, Metrics.spacingTiny)
            }
        }
        .frame(maxWidth: .infinity)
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
                member: MemberRoute(id: user.id, username: user.username),
                stats: ProfileStats(ratings: [], summaries: [])
            )
        }
    }
}
