import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// A row of posters, numbered when ranked like the TV app's Top Shows, holding its place with placeholders until the shows land.
struct SearchPosterShelf: View {
    /// The shelf's heading, or nil when the section above it gives its own.
    let title: Text?
    /// The zoom section of its posters; when it changes, such as for another service, the shelf starts again from its first card.
    let section: String
    let shows: [TmdbShowSummary]
    /// How many cards to hold places for while the shows are on the way, so nothing on the page moves as they land.
    let expected: Int
    var ranked = false
    /// A line under a show's poster, such as the day it leaves.
    var captions: [Int: Text] = [:]
    /// Lets a poster's menu say the member isn't interested, as Picks for You does.
    var notInterested: ((TmdbShowSummary) -> Void)?
    let model: SearchModel
    let zoom: Namespace.ID
    let library: UserLibrary
    let userID: UUID
    @WideScaledMetric(relativeTo: .footnote) private var posterWidth = SearchViewConstants.shelfPosterWidth
    @State private var position = ScrollPosition(edge: .leading)

    private var shown: [TmdbShowSummary] {
        Array(shows.prefix(SearchViewConstants.shelfLimit))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            if let title {
                SectionHeader(title)
                    .padding(.horizontal, Metrics.spacingMedium)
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
        ForEach(0..<min(expected, SearchViewConstants.shelfLimit), id: \.self) { index in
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
        return NavigationLink(value: ShowRoute(show).zooming(from: source)) {
            HStack(alignment: .posterBottom, spacing: 0) {
                if ranked { rank(place) }
                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                    ShowPosterCard(show: show, provider: model.badges[show.id], onShelf: captions[show.id] == nil)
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
            SearchPosterMenu(show: show, library: library, userID: userID, notInterested: notInterested.map { action in { action(show) } })
        }
    }

    /// The show's place in big rounded numerals standing on the poster's bottom edge, like the TV app's Top Shows.
    private func rank(_ place: Int) -> some View {
        Text(place, format: .number)
            .font(.system(size: SearchViewConstants.rankSize, weight: .heavy, design: .rounded))
            .foregroundStyle(Palette.secondaryText)
            .padding(.trailing, Metrics.spacingTiny)
            .alignmentGuide(.posterBottom) { $0[.lastTextBaseline] }
            .accessibilityLabel(Text("Number \(place)"))
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.searchModel
    @Previewable @Namespace var zoom
    let environment = PreviewSamples.environment()
    NavigationStack {
        SearchPosterShelf(
            title: Text(verbatim: "Trending This Week"),
            section: SearchViewConstants.trendingSection,
            shows: model.trending,
            expected: SearchViewConstants.shelfLimit,
            ranked: true,
            model: model,
            zoom: zoom,
            library: environment.data.members.library(for: PreviewSamples.user.id),
            userID: PreviewSamples.user.id
        )
    }
    .task { await model.loadTrending() }
}
