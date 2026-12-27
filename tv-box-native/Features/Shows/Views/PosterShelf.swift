import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// A row of posters, numbered when ranked like the TV app's Top Shows, holding its place with placeholders until the shows land.
struct PosterShelf: View {
    /// The shelf's heading, or nil when the section above it gives its own.
    let title: Text?
    /// The zoom section of its posters; when it changes, such as for another service, the shelf starts again from its first card.
    let section: String
    let shows: [TmdbShowSummary]
    /// How many cards to hold places for while the shows are on the way, so nothing on the page moves as they land.
    let expected: Int
    /// The most shows the shelf holds.
    var limit = ShowsViewConstants.shelfLimit
    var ranked = false
    /// A line under a show's poster, such as the day it leaves.
    var captions: [Int: Text] = [:]
    /// Where each show streams, for the mark on its poster.
    var badges: [Int: ResolvedProvider] = [:]
    let zoom: Namespace.ID
    let library: UserLibrary
    @WideScaledMetric(relativeTo: .footnote) private var posterWidth = ShowsViewConstants.shelfPosterWidth
    @State private var position = ScrollPosition(edge: .leading)

    private var shown: [TmdbShowSummary] {
        Array(shows.prefix(limit))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            if let title {
                SectionHeader(title)
                    .pageMargins()
            }
            Shelf {
                if shown.isEmpty {
                    placeholders
                } else {
                    ForEach(Array(shown.enumerated()), id: \.element.id) { index, show in
                        card(show, place: index + 1)
                            .shelfEntrance(at: index)
                    }
                }
            }
            .scrollPosition($position)
            .motionSensitiveAnimation(Motion.entrance, value: shown.map(\.id))
            .onChange(of: section) { position.scrollTo(edge: .leading) }
        }
        .accessibilityElement(children: .contain)
    }

    private var placeholders: some View {
        ForEach(0..<min(expected, limit), id: \.self) { index in
            HStack(alignment: .posterBottom, spacing: 0) {
                if ranked { rank(index + 1) }
                PosterCardPlaceholder()
                    .frame(width: posterWidth)
            }
            .placeholderBreathing()
            .transition(.opacity)
        }
        .accessibilityHidden(true)
    }

    private func card(_ show: TmdbShowSummary, place: Int) -> some View {
        let source = SearchViewConstants.zoom(section, show.id)
        return NavigationLink(value: PeopleRoute.show(ShowRoute(show).zooming(from: source))) {
            HStack(alignment: .posterBottom, spacing: 0) {
                if ranked { rank(place) }
                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                    ShowPosterCard(show: show, provider: badges[show.id], onShelf: captions[show.id] == nil)
                        .matchedTransitionSource(id: source, in: zoom)
                    if let caption = captions[show.id] {
                        caption
                            .textRole(.meta)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .foregroundStyle(Palette.secondaryText)
                    }
                }
                .frame(width: posterWidth)
            }
        }
        .buttonStyle(.pressable)
        .contextMenu {
            ShowPosterMenu(show: show, library: library)
        }
    }

    /// The show's place in big rounded numerals standing on the poster's bottom edge, like the TV app's Top Shows.
    private func rank(_ place: Int) -> some View {
        Text(place, format: .number)
            .font(.system(size: ShowsViewConstants.rankSize, weight: .heavy, design: .rounded))
            .foregroundStyle(Palette.secondaryText)
            .padding(.trailing, Metrics.spacingTiny)
            .alignmentGuide(.posterBottom) { $0[.lastTextBaseline] }
            .accessibilityLabel(Text("Number \(place)"))
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.searchModel
    @Previewable @Namespace var zoom
    NavigationStack {
        PosterShelf(
            title: Text(verbatim: "Trending This Week"),
            section: SearchViewConstants.trendingSection,
            shows: model.trending,
            expected: ShowsViewConstants.shelfLimit,
            ranked: true,
            zoom: zoom,
            library: PreviewSamples.library
        )
    }
    .task { await model.loadTrending() }
}
