import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// Someone's profile before they let you in: who they are, how many follow them, Follow, and why their shows aren't here.
struct ClosedProfile: View {
    let member: Member
    let card: MemberCard?
    let directory: MembersModel

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.spacingLarge) {
                ProfileHeader(
                    name: PersonName(member),
                    username: member.username,
                    followerCount: card?.followerCount ?? 0,
                    followingCount: card?.followingCount ?? 0,
                    member: MemberRoute(member),
                    opensLists: false
                )
                if directory.requests.contains(where: { $0.id == member.id }) { request }
                FollowControl(member: member, directory: directory)
                    .controlSize(.large)
                    .accessibilityIdentifier(AccessibilityID.MemberProfile.follow)
                explanation
            }
            .frame(maxWidth: Metrics.formMaxWidth)
            .padding(.vertical, Metrics.spacingSmall)
            .frame(maxWidth: .infinity)
            .pageMargins()
            .motionSensitiveAnimation(.snappy, value: directory.state(of: member))
            .motionSensitiveAnimation(.snappy, value: directory.requests.map(\.id))
        }
        .background(Palette.groupedBackground)
    }

    /// They asked first, so the answer comes before following them.
    private var request: some View {
        VStack(spacing: Metrics.spacingSmall) {
            Text("@\(member.username) wants to follow you")
                .textRole(.rowTitle)
                .multilineTextAlignment(.center)
            RequestButtons(member: member, directory: directory)
        }
        .frame(maxWidth: .infinity)
        .padding(Metrics.spacingMedium)
        .cardBackground()
    }

    private var explanation: some View {
        VStack(spacing: Metrics.spacingSmall) {
            Image(systemName: PeopleViewConstants.Symbol.locked)
                .font(.system(size: PeopleViewConstants.lockSymbolSize, weight: .semibold))
                .foregroundStyle(Palette.secondaryText)
                .frame(width: PeopleViewConstants.lockSize, height: PeopleViewConstants.lockSize)
                .background(Palette.quietFill, in: .circle)
                .accessibilityHidden(true)
            VStack(spacing: Metrics.spacingTiny) {
                Text("Shows Are Private")
                    .textRole(.rowTitle)
                Group {
                    if directory.state(of: member) == .requested {
                        Text("You've asked to follow @\(member.username). You'll see their shows once they accept.")
                    } else {
                        Text("Only people @\(member.username) approves can see what they watch.")
                    }
                }
                .textRole(.rowDetail)
                .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(Metrics.spacingLarge)
        .cardBackground()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityID.MemberProfile.locked)
    }
}

/// The same words for a name nobody has and for someone a block keeps apart, so neither can be told from the other.
struct NoOneFound: View {
    let username: String

    var body: some View {
        EmptyState(
            "No One Found",
            systemImage: MemberProfileViewConstants.Symbol.missing,
            description: Text("No one found with username @\(username).")
        )
    }
}

#Preview {
    @Previewable @State var directory = PreviewSamples.directory
    NavigationStack {
        if let member = directory.members.last {
            ClosedProfile(
                member: member, card: MemberCard(member: member, canSee: false, followerCount: 12, followingCount: 9), directory: directory
            )
        }
    }
    .task { await directory.load() }
}
