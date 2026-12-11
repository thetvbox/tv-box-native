import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The member's lists as one row of square collages, like Music's playlists shelf; the title opens them all.
struct HomeListsSection: View {
    let lists: [ShowListSummary]
    let owner: MemberRoute

    /// Widens with the text size, so the name under each collage wraps by words.
    @WideScaledMetric(relativeTo: .footnote) private var tileWidth = HomeViewConstants.listTileWidth

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader("Your Lists", seeAll: .library(owner, .lists, .recent), seeAllIdentifier: AccessibilityID.Home.listsSeeAll)
            Shelf {
                ForEach(lists, id: \.list.id) { summary in
                    NavigationLink(value: PeopleRoute.list(ListRoute(id: summary.list.id, owner: owner, name: summary.list.name))) {
                        ListCoverTile(summary: summary)
                            .frame(width: tileWidth)
                    }
                    .buttonStyle(.pressable)
                    .accessibilityIdentifier(AccessibilityID.Home.list(summary.list.id))
                }
            }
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
