import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxRecap

/// The shows finished this year, counted up over a wall of their posters.
struct RecapFinishedPage: View {
    let shows: [ShowActivity]
    let played: Bool

    var body: some View {
        RecapFitting(counts: RecapViewConstants.finishedPosterRows) { rows in
            page(showing: Array(shows.prefix(rows * RecapViewConstants.posterColumns)))
        }
    }

    private func page(showing shown: [ShowActivity]) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            RecapStat(title: "Shows Finished", played: played) {
                CountUpNumber(value: shows.count, played: played)
            }
            LazyVGrid(columns: columns, spacing: Metrics.spacingXSmall) {
                ForEach(Array(shown.enumerated()), id: \.element.showID) { index, show in
                    PosterImage(path: show.showPosterPath, size: .w185)
                        .recapReveal(played, order: index + RecapViewConstants.Beat.caption)
                }
            }
            .padding(.top, Metrics.spacingMedium)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(shown.map(\.showName), format: .list(type: .and)))
            if shows.count > shown.count {
                Text("And \(shows.count - shown.count) more.")
                    .font(.headline)
                    .recapReveal(played, order: shown.count + RecapViewConstants.Beat.caption)
            }
        }
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: Metrics.spacingXSmall), count: RecapViewConstants.posterColumns)
    }
}

#Preview {
    RecapFinishedPage(shows: PreviewSamples.yearRecap.finished, played: true)
        .padding()
}
