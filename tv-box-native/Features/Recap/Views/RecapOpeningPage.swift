import SwiftUI
import TVBoxDesignSystem

/// The first page: the year, large, and a nudge to swipe up.
struct RecapOpeningPage: View {
    let year: Int
    let played: Bool
    @ScaledMetric(relativeTo: .largeTitle) private var yearSize = RecapViewConstants.yearSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
            Text("Year in Review")
                .font(.headline)
                .recapReveal(played)
            Text(year, format: .number.grouping(.never))
                .font(.system(size: yearSize, weight: .black))
                .lineLimit(1)
                .minimumScaleFactor(RecapViewConstants.minimumTextScale)
                .accessibilityAddTraits(.isHeader)
                .recapReveal(played, order: RecapViewConstants.Beat.hero)
            Text("What you watched, finished, rated, and went back to.")
                .font(.title2.weight(.semibold))
                .recapReveal(played, order: RecapViewConstants.Beat.caption)
            Label("Swipe Up", systemImage: RecapViewConstants.Symbol.swipe)
                .font(.subheadline.weight(.semibold))
                .symbolEffect(
                    .bounce.up,
                    options: .repeat(.periodic(delay: RecapViewConstants.hintRepeatSeconds)),
                    isActive: played && !reduceMotion
                )
                .padding(.top, Metrics.spacingLarge)
                .recapReveal(played, order: RecapViewConstants.Beat.detail)
        }
    }
}

#Preview {
    RecapOpeningPage(year: 2026, played: true)
        .padding()
}
