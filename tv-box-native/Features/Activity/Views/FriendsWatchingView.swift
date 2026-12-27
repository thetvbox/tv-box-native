import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// Everything friends are watching now, as a grid, narrowed to one of them by face as the feed is, and to a genre.
struct FriendsWatchingView: View {
    let model: ActivityModel

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.spacingXSmall) {
                if model.people.count >= ActivityViewConstants.fewestFaces { PeopleFilterShelf(model: model) }
                if let genre {
                    AppliedFilterChip(title: Text(genre.name)) { model.choose(genre: nil) }
                        .pageMargins()
                }
            }
            .padding(.top, Metrics.spacingXSmall)
            .motionSensitiveAnimation(.snappy, value: model.genre)
            PosterGrid(spacing: Metrics.spacingMedium) {
                ForEach(model.watchingPage) { entry in
                    FriendWatchingTile(entry: entry, model: model)
                }
            }
            .padding(.vertical, Metrics.spacingMedium)
            .pageMargins()
            .motionSensitiveAnimation(.snappy, value: model.watchingPage.map(\.id))
        }
        .navigationTitle("Watching Now")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                GenreMenu(genres: model.genres.map(\.genre), chosen: genre) { model.choose(genre: $0?.id) }
                    .disabled(model.genres.isEmpty)
            }
        }
        .overlay {
            if model.watchingPage.isEmpty {
                EmptyState(
                    "Nobody's Watching Right Now",
                    systemImage: ActivityViewConstants.Symbol.empty,
                    description: Text("Shows friends are partway through land here.")
                )
            }
        }
    }

    private var genre: TmdbGenre? {
        model.genres.first { $0.id == model.genre }?.genre
    }
}

#Preview {
    let environment = PreviewSamples.environment()
    NavigationStack {
        FriendsWatchingView(model: environment.data.members.activity(for: PreviewSamples.user.id))
    }
}
