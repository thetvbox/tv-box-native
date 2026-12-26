import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// The members you've blocked, each with Unblock, like Blocked Contacts in the Settings app.
struct BlockedMembersView: View {
    let blocks: BlockList
    let directory: MembersModel
    /// The group's feed, which lets their activity through again.
    let activity: ActivityModel

    var body: some View {
        content
            .navigationTitle("Blocked Members")
            .readableContentWidth()
            .navigationBarTitleDisplayMode(.inline)
            .task { await load() }
            .errorAlert(message: blocks.saveError, dismiss: blocks.dismissSaveError)
    }

    @ViewBuilder private var content: some View {
        if blocks.phase == .failed || directory.phase == .failed {
            LoadFailureView(
                title: "Couldn't Load Blocked Members",
                message: blocks.loadError ?? directory.loadError,
                retryID: AccessibilityID.BlockedMembers.retry
            ) {
                await load()
            }
        } else if blocks.phase != .loaded || directory.phase != .loaded {
            LoadingIndicator()
        } else if blocked.isEmpty {
            EmptyState(
                "No Blocked Members",
                systemImage: SettingsViewConstants.Symbol.noBlocked,
                description: Text("To block someone, open their profile and choose Block from the More menu.")
            )
        } else {
            List(blocked) { member in
                row(member)
            }
        }
    }

    /// Blocked members still in the group, sorted the way Members sorts them.
    private var blocked: [Member] {
        directory.people(Array(blocks.blocked)).sorted(using: KeyPathComparator(\.nameForDisplay, comparator: .localizedStandard))
    }

    private func row(_ member: Member) -> some View {
        HStack(spacing: Metrics.spacingMedium) {
            PersonLabel(member: member)
            Button("Unblock") {
                Task { if await blocks.unblock(member.id) { await activity.refresh() } }
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .accessibilityLabel(Text("Unblock @\(member.username)"))
            .accessibilityIdentifier(AccessibilityID.BlockedMembers.member(member.username))
        }
    }

    private func load() async {
        async let members: Void = directory.load()
        await blocks.load()
        await members
    }
}

#Preview {
    let (members, user) = (PreviewSamples.environment().data.members, PreviewSamples.user)
    NavigationStack {
        BlockedMembersView(
            blocks: members.blocks(for: user.id), directory: members.directory(for: user.id), activity: members.activity(for: user.id)
        )
    }
}
