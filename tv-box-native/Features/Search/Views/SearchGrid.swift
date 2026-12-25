import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// The shows on screen narrowed by the filters, or a way out when nothing matches them.
struct SearchGrid: View {
    let model: SearchModel
    let routes: AppRoutes
    let library: UserLibrary
    let user: AppUser
    let zoom: Namespace.ID
    /// Names the shows alone, so loading and nothing found keep their own.
    let identifier: String

    private var filters: [SearchFacet] { routes.searchTokens }

    var body: some View {
        let shows = model.shows(filteredBy: filters)
        if model.isResolvingPlatforms(for: filters) {
            SearchLoadingGrid()
        } else if shows.isEmpty {
            nothing
        } else {
            grid(shows)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(identifier)
        }
    }

    private var nothing: some View {
        ContentUnavailableView {
            Label("No Matching Shows", systemImage: SearchViewConstants.Symbol.filter)
        } description: {
            Text(filters.isEmpty ? "Nothing fits all of that. Take something off above." : "No shows here match those filters.")
                .foregroundStyle(Palette.secondaryText)
        } actions: {
            if !filters.isEmpty {
                Button("Clear Filters") { routes.searchTokens = [] }
                    .secondaryActionStyle()
                    .accessibilityIdentifier(AccessibilityID.Search.clearFilters)
            }
        }
    }

    private func grid(_ shows: [TmdbShowSummary]) -> some View {
        PosterGrid(rowSpacing: Metrics.spacingMedium) {
            ForEach(Array(shows.enumerated()), id: \.element.id) { index, show in
                let source = SearchViewConstants.zoom(SearchViewConstants.gridSection, show.id)
                NavigationLink(value: ShowRoute(show).zooming(from: source)) {
                    ShowPosterCard(show: show, provider: model.badges[show.id], role: model.understood?.roles[show.id]?.title)
                        .matchedTransitionSource(id: source, in: zoom)
                }
                .buttonStyle(.pressable)
                .contextMenu { SearchPosterMenu(show: show, library: library, userID: user.id) }
                .shelfEntrance(at: index)
            }
        }
        .motionSensitiveAnimation(Motion.entrance, value: shows.map(\.id))
    }
}

/// A grid's heading over the filters on, with Clear All first and the Filter button that opens the rest.
struct SearchGridHeader: View {
    let model: SearchModel
    @Bindable var routes: AppRoutes
    let title: Text

    var body: some View {
        let options = model.options(for: routes.searchTokens)
        let terms = model.isSearching ? model.understood?.usedTerms ?? [] : []
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            SectionHeader(title)
            if !options.isEmpty || !routes.searchTokens.isEmpty || !terms.isEmpty {
                SearchFilterBar(model: model, filters: $routes.searchTokens, terms: terms) { term in
                    Task { await model.remove(term) }
                }
            }
        }
    }
}

/// Placeholder posters in the grid's own layout, so the shows land where they were waited for.
struct SearchLoadingGrid: View {
    var body: some View {
        PosterGrid(rowSpacing: Metrics.spacingMedium) {
            ForEach(0..<SearchViewConstants.gridPlaceholders, id: \.self) { _ in
                PosterCardPlaceholder()
            }
        }
        .placeholderBreathing()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Loading"))
        .accessibilityIdentifier(AccessibilityID.Search.loading)
    }
}

/// Why no shows came, with a way to try again.
struct SearchFailure: View {
    let message: String?
    let retry: () -> Void

    var body: some View {
        LoadFailureView(title: "Couldn't Load Shows", message: message, retryID: AccessibilityID.Search.retry) { retry() }
            .pageMargins()
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.searchModel
    @Previewable @Namespace var zoom
    let environment = PreviewSamples.environment()
    NavigationStack {
        ScrollView {
            SearchGridHeader(model: model, routes: environment.routes, title: Text(verbatim: "3 Shows"))
            SearchGrid(
                model: model, routes: environment.routes, library: PreviewSamples.library, user: PreviewSamples.user, zoom: zoom,
                identifier: AccessibilityID.Search.results
            )
        }
    }
    .task { await model.loadTrending() }
}
