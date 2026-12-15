import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// The members you've blocked, each with Unblock, like Blocked Contacts in the Settings app.
struct BlockedMembersView: View {
    let blocks: BlockList
    let directory: MembersModel

    var body: some View {
        content
            .navigationTitle("Blocked Members")
            .readableContentWidth()
            .navigationBarTitleDisplayMode(.inline)
            .accessibilityIdentifier(AccessibilityID.BlockedMembers.screen)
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
            ContentUnavailableView(
                "No Blocked Members",
                systemImage: LegalConstants.blockedSymbol,
                description: Text("To block someone, open their profile and choose Block from the More menu.")
                    .foregroundStyle(Palette.secondaryText)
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
            Monogram(name: PersonName(member), size: PeopleViewConstants.rowMonogramSize, textStyle: .subheadline)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(PersonName(member).full)
                    .font(.body.weight(.semibold))
                Text(verbatim: "@\(member.username)")
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            Button("Unblock") {
                Task { await blocks.unblock(member.id) }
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
