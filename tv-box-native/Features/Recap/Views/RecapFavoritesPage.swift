import SwiftUI
import TVBoxDesignSystem
import TVBoxRecap

/// The shows that took the most time this year, ranked.
struct RecapFavoritesPage: View {
    let shows: [RecapShow]
    let played: Bool

    var body: some View {
        RecapFitting(counts: RecapViewConstants.favoriteCounts) { count in
            page(showing: Array(shows.prefix(count)))
        }
    }

    private func detail(of show: RecapShow) -> Text {
        let episodes = Text("^[\(show.count) episode](inflect: true)")
        guard let hours = show.hours else { return episodes }
        return Text("\(episodes) · ^[\(hours) hour](inflect: true)")
    }

    private func page(showing shown: [RecapShow]) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
            RecapHeading("Most Watched")
                .recapReveal(played)
            ForEach(Array(shown.enumerated()), id: \.element.id) { index, show in
                RecapShowRow(show: show, rank: index + 1) {
                    detail(of: show)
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
