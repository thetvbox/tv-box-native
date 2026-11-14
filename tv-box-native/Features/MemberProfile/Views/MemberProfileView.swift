import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile
import TVBoxSocial

/// Another member's profile: their follows, stats, and shows, with Follow and Compare under their name and a share link.
struct MemberProfileView: View {
    let route: MemberRoute
    let user: AppUser
    let data: DataServices
    @State private var model: ProfileModel?
    @State private var member: Member?
    @State private var lookedUp = false
    @State private var followList: FollowList?
    @Environment(\.peopleStack) private var stack

    var body: some View {
        content
            .navigationTitle(Text(verbatim: "@\(route.username)"))
            .navigationBarTitleDisplayMode(.inline)
            .accessibilityIdentifier(AccessibilityID.MemberProfile.screen)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if let link = URL(string: ProfileViewConstants.profileLinkBase + route.username) {
                        ShareLink(item: link, subject: Text(verbatim: "@\(route.username)")) {
                            Label("Share Profile", systemImage: ProfileViewConstants.Symbol.share)
                        }
                        .accessibilityIdentifier(AccessibilityID.MemberProfile.share)
                    }
                }
            }
            .task { await load() }
            .sheet(item: $followList) { list in
                FollowListSheet(list: list, people: people(in: list), members: directory, user: user, data: data)
            }
    }

    private var directory: MembersModel {
        data.members.directory(for: user.id)
    }

    private var isYou: Bool {
        route.id == user.id
    }

    @ViewBuilder private var content: some View {
        if lookedUp, member == nil, directory.phase == .loaded {
            ContentUnavailableView(
                "No One Found",
                systemImage: MemberProfileViewConstants.Symbol.missing,
                description: Text("No one found with username @\(route.username).")
            )
        } else if let model, model.phase == .loaded, let member {
            ProfileBody(model: model, owner: ProfileOwner(member: route, isYou: isYou)) {
                header(member, model: model)
            }
        } else if model?.phase == .failed || directory.phase == .failed {
            ContentUnavailableView {
                Label("Couldn't Load This Profile", systemImage: AppSymbols.warning)
            } description: {
                (model?.loadError ?? directory.loadError).map { Text($0) } ?? Text("Check your connection and try again.")
            } actions: {
                Button("Try Again") { Task { await load() } }
                    .buttonStyle(.glass)
                    .accessibilityIdentifier(AccessibilityID.MemberProfile.retry)
            }
        } else {
            ProgressView()
                .controlSize(.large)
        }
    }

    private func header(_ member: Member, model: ProfileModel) -> some View {
        VStack(spacing: Metrics.spacingMedium) {
            ProfileHeader(
                name: PersonName(member),
                username: member.username,
                followerCount: model.followerCount,
                followingCount: model.followingCount,
                onFollowers: { followList = .followers },
                onFollowing: { followList = .following }
            )
            if !isYou {
                MemberActions(member: member, directory: directory) {
                    await model.reloadFollows()
                } onCompare: {
                    stack?.open(.compare(route))
                }
            }
        }
    }

    private func people(in list: FollowList) -> [Member] {
        guard let model else { return [] }
        return directory.people(list == .followers ? model.followerIDs : model.followingIDs)
    }

    /// Finds the member, reading the directory again if they joined since, and their profile; yours is the one Profile already keeps.
    private func load() async {
        if model == nil {
            model = isYou ? data.members.profile(for: user.id) : data.members.publicProfile(of: route.id)
        }
        let (directory, memberID) = (directory, route.id)
        async let found = directory.lookUp(memberID)
        await model?.load()
        member = await found
        lookedUp = true
    }
}

/// Follow and Compare side by side under a member's name, like the App Store's Get and Share under an app.
private struct MemberActions: View {
    let member: Member
    let directory: MembersModel
    let onFollowChange: () async -> Void
    let onCompare: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Metrics.spacingSmall))
            : AnyLayout(HStackLayout(spacing: Metrics.spacingSmall))
        layout {
            FollowButton(isFollowing: directory.isFollowing(member), name: member.username) {
                Task {
                    if directory.isFollowing(member) {
                        await directory.unfollow(member)
                    } else {
                        await directory.follow(member)
                    }
                    await onFollowChange()
                }
            }
            .accessibilityIdentifier(AccessibilityID.MemberProfile.follow)
            Button(action: onCompare) {
                Label("Compare", systemImage: MemberProfileViewConstants.Symbol.compare)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.secondaryFillLabel)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(Palette.secondaryFill)
            .accessibilityIdentifier(AccessibilityID.MemberProfile.compare)
        }
        .controlSize(.large)
    }
}

#Preview {
    let environment = AppEnvironment(mode: .uiTest(.watching))
    NavigationStack {
        MemberProfileView(route: MemberRoute(id: UUID(), username: "ada"), user: AppUser.sample(), data: environment.data)
    }
}
