import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// A list as a row: its poster collage, its name, how many shows it holds, and whatever the page adds at the end.
struct ListRow<Trailing: View>: View {
    let summary: ShowListSummary
    var coverSize = TmdbImage.Size.w154
    @ViewBuilder let trailing: Trailing
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Metrics.spacingSmall) {
            // The largest text takes the cover's room, so the name's words stay whole.
            if !typeSize.isAccessibilitySize {
                ListCover(paths: summary.coverPosterPaths, size: coverSize)
                    .frame(width: ShowsViewConstants.listCoverWidth)
            }
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(summary.list.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.primary)
                Text("^[\(summary.itemCount) show](inflect: true)")
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing
        }
        .accessibilityElement(children: .combine)
    }
}

/// A list's posters in a poster-shaped frame, so every cover is the same size however many shows it has.
struct ListCover: View {
    let paths: [String?]
    var size = TmdbImage.Size.w154

    var body: some View {
        Color.clear
            .aspectRatio(ShowsViewConstants.posterAspectRatio, contentMode: .fit)
            .overlay { PosterCollage(paths: paths, size: size) }
    }
}

#Preview {
    let lists = OfflineGroupSeeds.lists(now: .now).lists
    List(lists, id: \.id) { list in
        ListRow(summary: ShowListSummary(list: list, itemCount: 4)) {}
    }
}
