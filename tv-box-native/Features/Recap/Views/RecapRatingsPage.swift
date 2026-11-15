import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxRecap

/// How many shows were rated this year, their average, and the highest rated of them.
struct RecapRatingsPage: View {
    let recap: YearRecap
    let played: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            RecapStat(title: "Shows Rated", caption: average, played: played) {
                CountUpNumber(value: recap.ratings.count, played: played)
            }
            if let top = recap.topRated {
                Text("Highest Rated")
                    .font(.headline)
                    .padding(.top, Metrics.spacingLarge)
                    .recapReveal(played, order: RecapViewConstants.Beat.detail)
                AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingMedium)) {
                    PosterImage(path: top.showPosterPath)
                        .frame(width: RecapViewConstants.topRatedPosterWidth)
                    VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
                        Text(top.showName)
                            .font(.title2.weight(.bold))
                        StarsLabel(rating: top.rating)
                            .font(.title3.weight(.semibold))
                    }
                }
                .accessibilityElement(children: .combine)
                .recapSlide(played, order: RecapViewConstants.Beat.extra)
            }
        }
    }

    private var average: Text? {
        recap.averageRating.map { Text("Averaging \($0, format: .number.precision(.fractionLength(1))) stars.") }
    }
}

#Preview {
    RecapRatingsPage(recap: PreviewSamples.yearRecap, played: true)
        .padding()
}
