import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// A list as a collage of its posters with its name and count under it, like a playlist in Music; Home and profiles draw lists alike.
struct ListCoverTile: View {
    let summary: ShowListSummary

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            ListCover(paths: summary.coverPosterPaths)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(summary.list.name)
                    .font(.footnote.weight(.semibold))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text("^[\(summary.itemCount) show](inflect: true)")
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    let list = OfflineGroupSeeds.lists(now: .now).lists[0]
    ListCoverTile(summary: ShowListSummary(list: list, itemCount: 4))
        .frame(width: HomeViewConstants.tileMinimumWidth)
        .padding()
}
