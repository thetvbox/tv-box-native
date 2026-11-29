import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// The member's lists as a row of square collages, like Music's playlists shelf; each opens its list.
struct ListsShelf: View {
    let lists: [ShowListSummary]
    let owner: MemberRoute

    /// Widens with the text size, so the title under each tile wraps by words.
    @ScaledMetric(relativeTo: .footnote) private var tileWidth = HomeViewConstants.listTileWidth

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader("Your Lists")
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: Metrics.spacingSmall) {
                    ForEach(lists, id: \.list.id) { summary in
                        NavigationLink(value: PeopleRoute.list(ListRoute(id: summary.list.id, owner: owner, name: summary.list.name))) {
                            tile(summary)
                        }
                        .buttonStyle(.pressable)
                        .accessibilityIdentifier(AccessibilityID.Home.list(summary.list.id))
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
            .motionSensitiveAnimation(.snappy, value: lists.map(\.list.id))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.Home.lists)
        }
    }

    private func tile(_ summary: ShowListSummary) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            PosterCollage(paths: summary.coverPosterPaths)
            Text(summary.list.name)
                .font(.footnote.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            Text("^[\(summary.itemCount) show](inflect: true)")
                .font(.caption)
                .foregroundStyle(Palette.secondaryText)
        }
        .frame(width: tileWidth)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    let lists = OfflineGroupSeeds.lists(now: .now).lists.map { ShowListSummary(list: $0, itemCount: 4) }
    NavigationStack {
        ListsShelf(lists: lists, owner: PreviewSamples.route)
    }
}
