import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// Every show on the watchlist as a searchable poster grid, the App Store's See All for Home's shelf; a long press takes one off.
struct WatchlistGridView: View {
    let library: UserLibrary
    @State private var query = ""

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: ShowsViewConstants.gridMinimumWidth), spacing: Metrics.spacingSmall)]) {
                ForEach(shown) { item in
                    tile(item)
                }
            }
            .padding(.horizontal, Metrics.spacingMedium)
            .padding(.bottom, Metrics.spacingLarge)
            .motionSensitiveAnimation(.snappy, value: shown.map(\.showID))
        }
        .overlay { emptyState }
        .navigationTitle("Watchlist")
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $query, prompt: Text("Shows"))
        .accessibilityIdentifier(AccessibilityID.Watchlist.screen)
        .alert("Couldn't Save", isPresented: errorShown, presenting: library.watchlist.errorMessage) { _ in
            Button("OK", role: .cancel) {}
        } message: { message in
            Text(message)
        }
    }

    private var shown: [WatchlistItem] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return library.watchlist.rows }
        return library.watchlist.rows.filter { $0.showName.localizedStandardContains(trimmed) }
    }

    private func tile(_ item: WatchlistItem) -> some View {
        let source = HomeViewConstants.watchlistGridZoom(item.showID)
        return NavigationLink(value: PeopleRoute.show(ShowRoute(item).zooming(from: source))) {
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                PosterImage(path: item.showPosterPath)
                    .zoomSource(source)
                Text(item.showName)
                    .font(.footnote.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(AccessibilityID.Watchlist.show(item.showID))
        .contextMenu {
            Button("Remove from Watchlist", systemImage: HomeViewConstants.Symbol.removeFromWatchlist, role: .destructive) {
                Task { await remove(item) }
            }
        }
    }

    @ViewBuilder private var emptyState: some View {
        if library.watchlist.rows.isEmpty {
            ContentUnavailableView(
                "Nothing Saved for Later",
                systemImage: HomeViewConstants.Symbol.removeFromWatchlist,
                description: Text("Add a show to your watchlist from its page.")
            )
        } else if shown.isEmpty {
            ContentUnavailableView.search(text: query)
        }
    }

    private func remove(_ item: WatchlistItem) async {
        let message = String(localized: "Removed \(item.showName) from Watchlist")
        await library.watchlist.remove(showID: item.showID, undoMessage: message)
    }

    private var errorShown: Binding<Bool> {
        Binding(get: { library.watchlist.errorMessage != nil }, set: { shown in if !shown { library.watchlist.dismissError() } })
    }
}

#Preview {
    let environment = AppEnvironment(mode: .uiTest(.watching))
    NavigationStack {
        WatchlistGridView(library: environment.data.members.library(for: AppUser.sample().id))
    }
}
