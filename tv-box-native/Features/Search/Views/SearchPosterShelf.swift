import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// A row of posters, numbered when ranked like the TV app's Top Shows, with a line under any poster that has more to say.
struct SearchPosterShelf: View {
    /// The shelf's heading, or nil when the heading above it is its own control, as on the charts.
    let title: Text?
    let section: String
    let shows: [TmdbShowSummary]
    var ranked = false
    /// A line under a show's poster, such as the day it leaves.
    var captions: [Int: Text] = [:]
    let model: SearchModel
    let zoom: Namespace.ID
    let library: UserLibrary
    let userID: UUID
    @ScaledMetric(relativeTo: .footnote) private var posterWidth = SearchViewConstants.shelfPosterWidth

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            if let title {
                SectionHeader(title)
                    .padding(.horizontal, Metrics.spacingMedium)
            }
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: Metrics.spacingSmall) {
                    ForEach(Array(shows.prefix(SearchViewConstants.shelfLimit).enumerated()), id: \.element.id) { index, show in
                        let source = SearchViewConstants.zoom(section, show.id)
                        NavigationLink(value: ShowRoute(show).zooming(from: source)) {
                            HStack(alignment: .bottom, spacing: 0) {
                                if ranked { rank(index + 1) }
                                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                                    ShowPosterCard(show: show, provider: model.badges[show.id])
                                        .matchedTransitionSource(id: source, in: zoom)
                                    if let caption = captions[show.id] {
                                        caption
                                            .textRole(.meta)
                                            .foregroundStyle(Palette.secondaryText)
                                    }
                                }
                                .frame(width: posterWidth)
                            }
                        }
                        .buttonStyle(.pressable)
                        .contextMenu { SearchPosterMenu(show: show, library: library, userID: userID) }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
        }
        .accessibilityElement(children: .contain)
    }

    /// The show's place in big rounded numerals beside its poster, like the TV app's Top Shows.
    private func rank(_ place: Int) -> some View {
        Text(place, format: .number)
            .font(.system(size: SearchViewConstants.rankSize, weight: .heavy, design: .rounded))
            .foregroundStyle(Palette.secondaryText)
            .padding(.trailing, Metrics.spacingTiny)
            .padding(.bottom, SearchViewConstants.rankBottomInset)
            .accessibilityLabel(Text("Number \(place)"))
    }
}
