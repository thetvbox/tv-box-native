import SwiftUI
import TVBoxDesignSystem
import TVBoxRecap

/// The shows with the most episodes watched this year, ranked.
struct RecapFavoritesPage: View {
    let shows: [RecapShow]
    let played: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
            RecapHeading("Most Watched")
                .recapReveal(played)
            ForEach(Array(shows.enumerated()), id: \.element.id) { index, show in
                RecapShowRow(show: show, rank: index + 1) {
                    Text("^[\(show.count) episode](inflect: true)")
                }
                .recapSlide(played, order: index + 1)
            }
        }
    }
}

#Preview {
    RecapFavoritesPage(shows: PreviewSamples.yearRecap.topShows, played: true)
        .padding()
}
