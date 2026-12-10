import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The member's lists as square collages, two across like the tiles above, like Music's playlists; the title opens them all.
struct HomeListsSection: View {
    let lists: [ShowListSummary]
    let owner: MemberRoute
    @TileMinimumWidth(HomeViewConstants.tileMinimumWidth) private var minimumWidth

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader("Your Lists", seeAll: .library(owner, .lists, .recent), seeAllIdentifier: AccessibilityID.Home.listsSeeAll)
            TileGrid(minimumWidth: minimumWidth, spacing: Metrics.spacingMedium) {
                ForEach(lists.prefix(HomeViewConstants.listsPreviewCount), id: \.list.id) { summary in
                    NavigationLink(value: PeopleRoute.list(ListRoute(id: summary.list.id, owner: owner, name: summary.list.name))) {
                        ListCoverTile(summary: summary)
                    }
                    .buttonStyle(.pressable)
                    .accessibilityIdentifier(AccessibilityID.Home.list(summary.list.id))
                }
            }
            .padding(.horizontal, Metrics.spacingMedium)
            .motionSensitiveAnimation(.snappy, value: lists.map(\.list.id))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.Home.lists)
        }
    }
}

#Preview {
    let lists = OfflineGroupSeeds.lists(now: .now).lists.map { ShowListSummary(list: $0, itemCount: 4) }
    NavigationStack {
        HomeListsSection(lists: lists, owner: PreviewSamples.route)
    }
}
