import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile
import TVBoxSocial

/// Another member's profile: follows, stats, and shows, with Follow and Compare, a share link, and Report and Block in a menu.
struct MemberProfileView: View {
    let route: MemberRoute
    let user: AppUser
    let data: DataServices
    @State private var model: ProfileModel?
    @State private var member: Member?
    @State private var lookedUp = false
    @State private var reporting = false
    @State private var confirmingBlock = false
    @Environment(\.peopleStack) private var stack

    var body: some View {
        content
            .navigationTitle(Text(verbatim: "@\(route.username)"))
            .navigationBarTitleDisplayMode(.inline)
            .accessibilityIdentifier(AccessibilityID.MemberProfile.screen)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if let link = WebLink.profile(route.username) {
                        ShareLink(item: link, subject: Text(verbatim: "@\(route.username)")) {
                            Label("Share Profile", systemImage: ProfileViewConstants.Symbol.share)
                        }
                        .accessibilityIdentifier(AccessibilityID.MemberProfile.share)
                    }
                }
                if !isYou {
                    ToolbarItem(placement: .topBarTrailing) { safetyMenu }
                }
            }
            .task { await load() }
            .errorAlert(message: model?.saveError) { model?.dismissSaveError() }
            .background { Color.clear.followSaveErrorAlert(directory) }
            .background { Color.clear.errorAlert(message: reporting ? nil : blocks.saveError, dismiss: blocks.dismissSaveError) }
            .confirmationDialog(Text(verbatim: "Block @\(route.username)?"), isPresented: $confirmingBlock, titleVisibility: .visible) {
                Button("Block", role: .destructive) {
                    Task { await block() }
                }
                .accessibilityIdentifier(AccessibilityID.MemberProfile.confirmBlock)
            } message: {
                Text("You'll stop following each other and won't see each other's activity, ratings, or lists. They won't be told.")
            }
            .sheet(isPresented: $reporting) {
                MemberReportSheet(member: route, blocks: blocks) {
                    await block()
                }
            }
            .sensoryFeedback(.success, trigger: blocks.isBlocked(route.id)) { _, blocked in blocked }
            .undoToast(data.members.library(for: user.id).undo)
    }

    /// Report and Block behind the ellipsis, like Messages and Threads keep them out of the way of everyday actions.
    private var safetyMenu: some View {
        Menu("More", systemImage: MemberProfileViewConstants.Symbol.more) {
            Button {
                reporting = true
            } label: {
                Label { Text(verbatim: "Report @\(route.username)…") } icon: {
                    Image(systemName: MemberProfileViewConstants.Symbol.report)
                }
            }
            .accessibilityIdentifier(AccessibilityID.MemberProfile.report)
            if blocks.isBlocked(route.id) {
                Button {
                    Task { await unblock() }
                } label: {
                    Label { Text(verbatim: "Unblock @\(route.username)") } icon: {
                        Image(systemName: MemberProfileViewConstants.Symbol.unblock)
                    }
                }
                .accessibilityIdentifier(AccessibilityID.MemberProfile.unblock)
            } else {
                Button(role: .destructive) {
                    confirmingBlock = true
                } label: {
                    Label { Text(verbatim: "Block @\(route.username)…") } icon: {
                        Image(systemName: MemberProfileViewConstants.Symbol.block)
                    }
                }
                .accessibilityIdentifier(AccessibilityID.MemberProfile.block)
            }
        }
        .accessibilityIdentifier(AccessibilityID.MemberProfile.more)
    }

    private var blocks: BlockList {
        data.members.blocks(for: user.id)
    }

    private var directory: MembersModel {
        data.members.directory(for: user.id)
    }

    private var isYou: Bool {
        route.id == user.id
    }

    @ViewBuilder private var content: some View {
        if !isYou, blocks.isBlocked(route.id) {
            ContentUnavailableView {
                Label { Text(verbatim: "@\(route.username) Is Blocked") } icon: {
                    Image(systemName: MemberProfileViewConstants.Symbol.blocked)
                }
            } description: {
                Text("You don't see each other's activity, ratings, or lists, and neither of you can follow the other.")
            } actions: {
                // Words only: the slashed hand's thin strokes blur to grey on the fill and fail the contrast audit.
                Button("Unblock") {
                    Task { await unblock() }
                }
                .buttonStyle(.glassProminent)
                .tint(Palette.prominentFill)
                .accessibilityLabel(Text("Unblock @\(route.username)"))
                .accessibilityIdentifier(AccessibilityID.MemberProfile.unblock)
            }
            .accessibilityElement(children: .contain)
        } else if lookedUp, member == nil, directory.phase == .loaded {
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
            LoadFailureView(
                title: "Couldn't Load This Profile",
                message: model?.loadError ?? directory.loadError,
                retryID: AccessibilityID.MemberProfile.retry
            ) {
                await load()
            }
        } else {
            LoadingIndicator()
        }
    }

    private func header(_ member: Member, model: ProfileModel) -> some View {
        VStack(spacing: Metrics.spacingMedium) {
            ProfileHeader(
                name: PersonName(member),
                username: member.username,
                followerCount: model.followerCount,
                followingCount: model.followingCount,
                member: route,
                stats: model.stats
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

    /// Finds the member, reading the directory again if they joined since, and their profile; yours is the one Profile already keeps.
    private func load() async {
        if model == nil {
            model = isYou ? data.members.profile(for: user.id) : data.members.publicProfile(of: route.id)
        }
        let (directory, memberID, blocks) = (directory, route.id, blocks)
        async let found = directory.lookUp(memberID)
        async let blocked: Void = blocks.load()
        await model?.load()
        member = await found
        await blocked
        lookedUp = true
    }

    /// A block ends the follows both ways on the server, so the follow lists are read again to match.
    private func block() async {
        guard await blocks.block(route.id) else { return }
        await directory.refresh()
    }

    /// Unblocking lets their activity through again, so the profile reads it afresh.
    private func unblock() async {
        guard await blocks.unblock(route.id) else { return }
        await model?.refresh()
    }
}

/// Follow and Compare side by side under a member's name, like the App Store's Get and Share under an app.
private struct MemberActions: View {
    let member: Member
    let directory: MembersModel
    let onFollowChange: () async -> Void
    let onCompare: () -> Void

    var body: some View {
        AdaptiveStack(accessible: VStackLayout(spacing: Metrics.spacingSmall)) {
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
    let environment = PreviewSamples.environment()
    NavigationStack {
        MemberProfileView(route: MemberRoute(id: UUID(), username: "ada"), user: PreviewSamples.user, data: environment.data)
    }
}
