import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile
import TVBoxSocial

/// Another member's profile: their shows with Follow and Compare once they can be seen, and only who they are until then.
struct MemberProfileView: View {
    let route: MemberRoute
    let user: AppUser
    let data: DataServices
    @State private var card: MemberCardModel
    @State private var model: ProfileModel?
    @State private var isLoading = false
    @State private var reporting = false
    @State private var confirmingBlock = false
    @Environment(\.peopleStack) private var stack

    init(route: MemberRoute, user: AppUser, data: DataServices) {
        self.route = route
        self.user = user
        self.data = data
        _card = State(initialValue: data.members.card(of: route.username, viewer: user.id))
    }

    var body: some View {
        content
            .fittingNavigationTitle(Text(verbatim: "@\(route.username)"))
            .accessibilityIdentifier(AccessibilityID.MemberProfile.screen)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if let link = WebLink.profile(route.username) {
                        ShareLink(item: link, subject: Text(verbatim: "@\(route.username)")) {
                            Label("Share Profile", systemImage: AppSymbols.share)
                        }
                        .accessibilityIdentifier(AccessibilityID.MemberProfile.share)
                    }
                }
                if !isYou { safetyMenu }
            }
            .task { await load() }
            // Being let in, or unfollowing someone private, turns the page into the other kind of profile.
            .onChange(of: card.canSee) { if !isLoading { Task { await load() } } }
            .motionSensitiveAnimation(.snappy, value: card.canSee)
            .errorAlert(message: model?.saveError) { model?.dismissSaveError() }
            .background { Color.clear.errorAlert(message: reporting ? nil : blocks.saveError, dismiss: blocks.dismissSaveError) }
            .confirmationDialog(Text("Block @\(route.username)?"), isPresented: $confirmingBlock, titleVisibility: .visible) {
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
    }

    /// Report and Block in the system's overflow menu, out of the way of everyday actions as Messages keeps them.
    private var safetyMenu: some ToolbarContent {
        AdaptiveOverflowMenu {
            Button("Report @\(route.username)…", systemImage: MemberProfileViewConstants.Symbol.report) { reporting = true }
            if blocks.isBlocked(route.id) {
                Button("Unblock @\(route.username)", systemImage: MemberProfileViewConstants.Symbol.unblock) {
                    Task { await unblock() }
                }
            } else {
                Button("Block @\(route.username)…", systemImage: MemberProfileViewConstants.Symbol.block, role: .destructive) {
                    confirmingBlock = true
                }
            }
        }
    }

    private var blocks: BlockList {
        data.members.blocks(for: user.id)
    }

    private var directory: MembersModel {
        data.members.directory(for: user.id)
    }

    private var activity: ActivityModel {
        data.members.activity(for: user.id)
    }

    private var isYou: Bool {
        route.id == user.id
    }

    @ViewBuilder private var content: some View {
        if !isYou, blocks.isBlocked(route.id) {
            ContentUnavailableView {
                Label("@\(route.username) Is Blocked", systemImage: MemberProfileViewConstants.Symbol.blocked)
            } description: {
                Text("You don't see each other's activity, ratings, or lists, and neither of you can follow the other.")
                    .foregroundStyle(Palette.secondaryText)
            } actions: {
                Button("Unblock") {
                    Task { await unblock() }
                }
                .prominentActionStyle()
                .accessibilityLabel(Text("Unblock @\(route.username)"))
                .accessibilityIdentifier(AccessibilityID.MemberProfile.unblock)
            }
            .accessibilityElement(children: .contain)
        } else if card.isMissing {
            NoOneFound(username: route.username)
        } else if card.canSee, let model, model.phase == .loaded, let member = card.member {
            ProfileBody(model: model, owner: ProfileOwner(member: route, isYou: isYou)) {
                header(member, model: model)
            }
        } else if card.phase == .failed || (card.canSee && model?.phase == .failed) {
            LoadFailureView(
                title: "Couldn't Load This Profile",
                message: card.errorMessage ?? model?.loadError,
                retryID: AccessibilityID.MemberProfile.retry
            ) {
                await load()
            }
        } else if !card.canSee, card.phase == .loaded, let member = card.member {
            ClosedProfile(member: member, card: card.card, directory: directory)
                .pullToRefresh { await load() }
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
                member: route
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

    /// Finds who it is, then reads their shows once they're the member's to see; each part shows as soon as it lands.
    private func load() async {
        isLoading = true
        defer { isLoading = false }
        let blocks = blocks
        async let blocked: Void = blocks.load()
        var couldSee: Bool
        repeat {
            await card.load()
            couldSee = card.canSee
            if couldSee {
                let profile = isYou ? data.members.profile(for: user.id) : data.members.publicProfile(of: route.id)
                model = profile
                await profile.load()
                await profile.refreshIfStale()
            } else if card.phase == .loaded {
                model = nil
                data.members.forgetProfile(of: route.id)
            }
        } while couldSee != card.canSee && !Task.isCancelled
        await blocked
    }

    /// A block ends the follows both ways and hides each one's activity, so both are read again to match.
    private func block() async {
        guard await blocks.block(route.id) else { return }
        async let feed: Void = activity.refresh()
        await directory.refresh()
        await feed
    }

    /// Unblocking lets their activity through again, so the profile and the feed read it afresh.
    private func unblock() async {
        guard await blocks.unblock(route.id) else { return }
        async let feed: Void = activity.refresh()
        await card.load()
        await model?.refresh()
        await feed
    }
}

/// Follow and Compare side by side under a member's name, or stacked where both don't fit, like Get and Share in the App Store.
private struct MemberActions: View {
    let member: Member
    let directory: MembersModel
    let onFollowChange: () async -> Void
    let onCompare: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Metrics.spacingSmall) { buttons }
            VStack(spacing: Metrics.spacingSmall) { buttons }
        }
        .controlSize(.large)
    }

    @ViewBuilder private var buttons: some View {
        FollowControl(member: member, directory: directory, onChange: onFollowChange)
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
}

#Preview {
    let environment = PreviewSamples.environment()
    NavigationStack {
        MemberProfileView(route: MemberRoute(id: UUID(), username: "ada"), user: PreviewSamples.user, data: environment.data)
    }
}
