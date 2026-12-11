import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// Everything friends are watching now, as a grid under the same row of faces as the feed, with a Genres menu to narrow it.
struct FriendsWatchingView: View {
    let model: ActivityModel

    var body: some View {
        ScrollView {
            if model.people.count > 1 {
                ActivityPeopleRow(model: model)
                    .padding(.top, Metrics.spacingXSmall)
            }
            PosterGrid(spacing: Metrics.spacingMedium) {
                ForEach(model.watching) { entry in
                    FriendWatchingTile(entry: entry, model: model)
                }
            }
            .padding(Metrics.spacingMedium)
            .motionSensitiveAnimation(.snappy, value: model.watching.map(\.id))
        }
        .navigationTitle("Watching Now")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                GenreMenu(model: model)
            }
        }
        .overlay {
            if model.watching.isEmpty {
                if model.isFiltering {
                    ContentUnavailableView {
                        Label("No Matching Shows", systemImage: ActivityViewConstants.Symbol.filter)
                    } actions: {
                        Button("Clear Filters") { model.clearFilters() }
                            .accessibilityIdentifier(AccessibilityID.Activity.clearFilters)
                    }
                } else {
                    ContentUnavailableView(
                        "Nobody's Watching Right Now",
                        systemImage: ActivityViewConstants.Symbol.empty,
                        description: Text("Shows friends are partway through land here.")
                    )
                }
            }
        }
    }
}

/// The genres of what friends are watching as a menu of checkmarks, like Mail's filter, with no counts to read.
private struct GenreMenu: View {
    let model: ActivityModel

    var body: some View {
        Menu {
            ForEach(model.genres) { genre in
                Toggle(genre.genre.name, isOn: picked(genre))
            }
            if !model.selectedGenres.isEmpty {
                Divider()
                Button("All Genres", systemImage: ActivityViewConstants.Symbol.clearGenres) { model.clearGenres() }
            }
        } label: {
            Label("Genres", systemImage: symbol)
        }
        .disabled(model.genres.isEmpty)
        .sensoryFeedback(.selection, trigger: model.selectedGenres)
        .accessibilityIdentifier(AccessibilityID.Activity.genres)
    }

    private var symbol: String {
        model.selectedGenres.isEmpty ? ActivityViewConstants.Symbol.filter : ActivityViewConstants.Symbol.filterOn
    }

    private func picked(_ genre: ActivityGenre) -> Binding<Bool> {
        Binding(get: { model.selectedGenres.contains(genre.id) }, set: { _ in model.toggle(genre: genre.id) })
    }
}

#Preview {
    let environment = PreviewSamples.environment()
    NavigationStack {
        FriendsWatchingView(model: environment.data.members.activity(for: PreviewSamples.user.id))
    }
}
