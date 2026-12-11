import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// Posters in as many columns as fit (an even count past two), widening with the text size so titles never break mid-word.
struct PosterGrid<Content: View>: View {
    var spacing = Metrics.spacingSmall
    var rowSpacing: CGFloat?
    @ViewBuilder let content: () -> Content
    @WideScaledMetric(relativeTo: .body) private var minimumWidth = ShowsViewConstants.gridMinimumWidth
    @State private var width: CGFloat = 0

    var body: some View {
        LazyVGrid(columns: columns, spacing: rowSpacing) {
            content()
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }

    /// Adaptive until the grid knows its width, so the first frame already fills the row.
    private var columns: [GridItem] {
        guard width > 0 else { return [GridItem(.adaptive(minimum: minimumWidth), spacing: spacing, alignment: .top)] }
        let count = GridColumns.count(fitting: width, minimum: minimumWidth, spacing: spacing)
        return Array(repeating: GridItem(.flexible(), spacing: spacing, alignment: .top), count: count)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.searchModel
    ScrollView {
        PosterGrid {
            ForEach(model.trending) { ShowPosterCard(show: $0) }
        }
    }
    .task { await model.loadTrending() }
}
