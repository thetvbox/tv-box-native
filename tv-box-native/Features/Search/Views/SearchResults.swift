import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// What typing finds: whoever was named, titles holding the words, shows a description could mean, then everything that fits.
struct SearchResults: View {
    let model: SearchModel
    let routes: AppRoutes
    let library: UserLibrary
    let zoom: Namespace.ID
    let onRetry: () -> Void

    var body: some View {
        if model.isThinking {
            VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                SearchThinking()
                SearchLoadingGrid()
            }
            .pageMargins()
        } else {
            switch model.resultsPhase {
            case .failed:
                SearchFailure(message: model.errorMessage, retry: onRetry)
            case .loaded where model.understood == nil && model.results.isEmpty && model.people.isEmpty:
                VStack(spacing: Metrics.spacingLarge) {
                    ContentUnavailableView.search(text: model.searchedQuery)
                    findFriend
                }
            // The last matches stay while the next ones load, as in the App Store, so the page changes once instead of blinking.
            case .loading where !model.pool.isEmpty, .loaded:
                found
            default:
                SearchLoadingGrid().pageMargins()
            }
        }
    }

    private var found: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingLarge) {
            if let understood = model.understood, !understood.people.isEmpty {
                SearchPersonHeader(people: understood.people)
                    .pageMargins()
                    .padding(.top, Metrics.spacingSmall)
            }
            if !model.titleMatches.isEmpty {
                shelf(Text("Titles"), SearchViewConstants.titlesSection, model.titleMatches)
                    .accessibilityIdentifier(AccessibilityID.Search.titles)
            }
            if let guesses = model.understood?.guesses, !guesses.isEmpty {
                shelf(Text("Best Guesses"), SearchViewConstants.guessesSection, guesses)
                    .accessibilityIdentifier(AccessibilityID.Search.guesses)
            }
            if !model.people.isEmpty {
                SearchPeopleShelf(people: model.people) { routes.searchQuery = $0.name }
            }
            if !isOnlyElsewhere {
                matches.pageMargins()
            } else if let understood = model.understood {
                SearchNotes(understood: understood).pageMargins()
            }
            if model.understood == nil { findFriend }
        }
    }

    /// The way on for a friend's name typed here, which this page would otherwise take for a show or an actor.
    @ViewBuilder private var findFriend: some View {
        if let name = SearchFriendRow.name(in: model.searchedQuery) {
            SearchFriendRow(name: name) { routes.searchQuery = SearchViewConstants.memberPrefix + name }
                .pageMargins()
        }
    }

    /// Whether the shelves above already hold all there is, so an empty grid under them says nothing.
    private var isOnlyElsewhere: Bool {
        guard let understood = model.understood else { return model.results.isEmpty }
        return understood.shows.isEmpty && !understood.guesses.isEmpty
    }

    private var matches: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            let count = model.shows(filteredBy: routes.searchTokens).count
            SearchGridHeader(model: model, routes: routes, title: Text("^[\(count) Show](inflect: true)"))
            if let understood = model.understood {
                SearchNotes(understood: understood)
            } else if let corrected = model.corrected {
                Text("Showing results for “\(corrected)”")
                    .textRole(.meta)
            }
            SearchGrid(
                model: model, routes: routes, library: library, zoom: zoom, identifier: AccessibilityID.Search.results
            )
        }
    }

    private func shelf(_ title: Text, _ section: String, _ shows: [TmdbShowSummary]) -> some View {
        PosterShelf(
            title: title, section: section, shows: shows, expected: shows.count, badges: model.badges, zoom: zoom, library: library
        )
    }
}

/// Popular shows on the services and in the genres picked, with nothing typed.
struct SearchBrowsing: View {
    let model: SearchModel
    let routes: AppRoutes
    let library: UserLibrary
    let zoom: Namespace.ID
    let onRetry: () -> Void

    var body: some View {
        switch model.browsePhase {
        case .failed:
            SearchFailure(message: model.errorMessage, retry: onRetry)
        case .loaded:
            VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                SearchGridHeader(model: model, routes: routes, title: title)
                SearchGrid(
                    model: model, routes: routes, library: library, zoom: zoom, identifier: AccessibilityID.Search.browse
                )
            }
            .pageMargins()
        default:
            SearchLoadingGrid().pageMargins()
        }
    }

    private var title: Text {
        let services = routes.searchTokens.compactMap { filter -> String? in
            if case .platform(let name) = filter { name } else { nil }
        }
        guard !services.isEmpty else { return Text("Popular Shows") }
        return Text("Popular on \(services.formatted(.list(type: .and)))")
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.searchModel
    @Previewable @Namespace var zoom
    let environment = PreviewSamples.environment()
    NavigationStack {
        ScrollView {
            SearchResults(
                model: model, routes: environment.routes, library: PreviewSamples.library, zoom: zoom
            ) {}
        }
    }
    .task { await model.search("nora vale shows") }
}
