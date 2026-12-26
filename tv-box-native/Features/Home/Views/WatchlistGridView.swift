import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// Every show on the watchlist as a searchable poster grid, behind Home's See All; a long press starts one or takes it off.
struct WatchlistGridView: View {
    let library: UserLibrary
    @State private var query = ""

    var body: some View {
        ScrollView {
            PosterGrid {
                ForEach(shown) { item in
                    tile(item)
                }
            }
            .pageMargins()
            .padding(.bottom, Metrics.spacingLarge)
            .motionSensitiveAnimation(.snappy, value: shown.map(\.showID))
        }
        .overlay { emptyState }
        .navigationTitle("Watchlist")
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $query, prompt: Text("Shows"))
        .accessibilityIdentifier(AccessibilityID.Watchlist.screen)
        .errorAlert(message: library.shelfError, dismiss: library.dismissShelfError)
    }

    private var shown: [WatchlistItem] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return library.watchlist.rows }
        return library.watchlist.rows.filter { $0.showName.localizedStandardContains(trimmed) }
    }

    private func tile(_ item: WatchlistItem) -> some View {
        let source = HomeViewConstants.watchlistGridZoom(item.showID)
        return NavigationLink(value: PeopleRoute.show(ShowRoute(item.show).zooming(from: source))) {
            NamedPoster(show: item.show)
                .zoomSource(source)
        }
        .buttonStyle(.pressable)
        .accessibilityIdentifier(AccessibilityID.Watchlist.show(item.showID))
        .contextMenu {
            StartWatchingMenuButton(show: item.show, library: library)
            Button("Remove from Watchlist", systemImage: HomeViewConstants.Symbol.removeFromWatchlist, role: .destructive) {
                Task { await library.removeFromWatchlist(item.show) }
            }
        }
    }

    @ViewBuilder private var emptyState: some View {
        if library.watchlist.rows.isEmpty {
            EmptyState(
                "Nothing Saved for Later",
                systemImage: HomeViewConstants.Symbol.removeFromWatchlist,
                description: Text("Add a show to your watchlist from its page.")
            )
        } else if shown.isEmpty {
            ContentUnavailableView.search(text: query)
        }
    }
}

#Preview {
    let environment = PreviewSamples.environment()
    NavigationStack {
        WatchlistGridView(library: environment.data.members.library(for: PreviewSamples.user.id))
    }
}
