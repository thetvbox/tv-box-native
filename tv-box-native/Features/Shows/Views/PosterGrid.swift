import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// Posters in as many columns as fit, widening with the text size so the titles under them never break mid-word.
struct PosterGrid<Content: View>: View {
    var spacing = Metrics.spacingSmall
    var rowSpacing: CGFloat?
    @ViewBuilder let content: () -> Content
    @ScaledMetric(relativeTo: .body) private var minimumWidth = ShowsViewConstants.gridMinimumWidth

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: minimumWidth), spacing: spacing, alignment: .top)], spacing: rowSpacing) {
            content()
        }
    }
}

#Preview {
    @Previewable @State var model = SearchModel(services: PreviewSamples.search, recents: RecentSearches(userID: PreviewSamples.user.id))
    ScrollView {
        PosterGrid {
            ForEach(model.trending) { ShowPosterCard(show: $0) }
        }
    }
    .task { await model.loadTrending() }
}
