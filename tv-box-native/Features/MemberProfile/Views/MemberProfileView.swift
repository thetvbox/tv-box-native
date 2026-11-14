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
                    }
                }
            }
            .task { await load() }
            .task { await directory.load() }
            .sheet(item: $followList) { list in
                FollowListSheet(list: list, people: people(in: list), members: directory, user: user, data: data)
            }
            .alert("Couldn't Save", isPresented: saveErrorShown, presenting: directory.saveError) { _ in
                Button("OK", role: .cancel) {}
            } message: { message in
                Text(message)
            }
    }

    private var directory: MembersModel {
        data.members.directory(for: user.id)
    }

    @ViewBuilder private var content: some View {
        if directory.phase == .loaded, directory.member(route.id) == nil {
            ContentUnavailableView(
                "No One Found",
                systemImage: MemberProfileViewConstants.Symbol.missing,
                description: Text("No one found with username @\(route.username).")
            )
        } else if let model, model.phase == .loaded, let member = directory.member(route.id) {
            ProfileBody(model: model, owner: ProfileOwner(member: route, isYou: route.id == user.id)) {
                header(member, model: model)
            }
        } else if model?.phase == .failed || directory.phase == .failed {
            ContentUnavailableView {
                Label("Couldn't Load This Profile", systemImage: AppSymbols.warning)
            } description: {
                (model?.loadError ?? directory.loadError).map { Text($0) } ?? Text("Check your connection and try again.")
            } actions: {
                Button("Try Again") {
                    Task {
                        await directory.load()
                        await load()
                    }
                }
                    .buttonStyle(.glass)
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
            if route.id != user.id {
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

    private func load() async {
        if model == nil { model = data.members.publicProfile(of: route.id) }
        await model?.load()
    }

    private var saveErrorShown: Binding<Bool> {
        Binding(get: { directory.saveError != nil }, set: { shown in if !shown { directory.dismissSaveError() } })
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
