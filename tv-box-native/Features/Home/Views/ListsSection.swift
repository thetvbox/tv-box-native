import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// The member's lists as square collages, two across like the tiles above, like Music's playlists; the title opens them all.
struct ListsSection: View {
    let lists: [ShowListSummary]
    let owner: MemberRoute
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader("Your Lists", seeAll: .library(owner, .lists, .recent), seeAllIdentifier: AccessibilityID.Home.listsSeeAll)
            TileGrid(minimumWidth: minimumWidth, spacing: Metrics.spacingMedium) {
                ForEach(lists.prefix(HomeViewConstants.listsPreviewCount), id: \.list.id) { summary in
                    NavigationLink(value: PeopleRoute.list(ListRoute(id: summary.list.id, owner: owner, name: summary.list.name))) {
                        tile(summary)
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

    private func tile(_ summary: ShowListSummary) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            PosterCollage(paths: summary.coverPosterPaths)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(summary.list.name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text("^[\(summary.itemCount) show](inflect: true)")
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .combine)
    }

    private var minimumWidth: CGFloat {
        typeSize.isAccessibilitySize
            ? HomeViewConstants.largeTileMinimumWidth : Metrics.artwork(HomeViewConstants.tileMinimumWidth, in: sizeClass)
    }
}

#Preview {
    let lists = OfflineGroupSeeds.lists(now: .now).lists.map { ShowListSummary(list: $0, itemCount: 4) }
    NavigationStack {
        ListsSection(lists: lists, owner: PreviewSamples.route)
    }
}
