import SwiftUI
import TVBoxDesignSystem
import TVBoxRecap

/// The first page, under a wall of the year's posters: the year, a line about it, its three headline numbers, and a nudge
/// to swipe up.
struct RecapOpeningPage: View {
    let recap: YearRecap
    let played: Bool
    @ScaledMetric(relativeTo: .largeTitle) private var yearSize = RecapViewConstants.yearSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.recapRoom) private var room

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
            Spacer(minLength: 0)
            RecapHeading("Year in Review")
                .recapReveal(played)
            Text(recap.year, format: .number.grouping(.never))
                .font(.system(size: yearSize, weight: .bold))
                .tracking(RecapViewConstants.figureTracking)
                .lineLimit(1)
                .minimumScaleFactor(RecapViewConstants.minimumTextScale)
                .accessibilityAddTraits(.isHeader)
                .recapReveal(played, order: RecapViewConstants.Beat.hero)
            Text("Your year in TV, from the first episode to the last finale.")
                .font(.title2.weight(.semibold))
                .recapReveal(played, order: RecapViewConstants.Beat.caption)
            AdaptiveStack(regular: HStackLayout(alignment: .top, spacing: Metrics.spacingExtraLarge)) {
                figure(recap.episodesWatched, label: "Episodes")
                figure(recap.showsWatched, label: "Shows")
                if recap.hoursWatched > 0 {
                    figure(recap.hoursWatched, label: "Hours")
                }
            }
            .padding(.top, Metrics.spacingSmall)
            .recapReveal(played, order: RecapViewConstants.Beat.detail)
            Label("Swipe Up", systemImage: RecapViewConstants.Symbol.swipe)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(RecapViewConstants.secondaryInk)
                .symbolEffect(
                    .bounce.up,
                    options: .repeat(.periodic(delay: RecapViewConstants.hintRepeatSeconds)),
                    isActive: played && !reduceMotion
                )
                .padding(.top, Metrics.spacingLarge)
                .recapReveal(played, order: RecapViewConstants.Beat.extra)
        }
        .frame(minHeight: room, alignment: .bottomLeading)
    }

    /// One headline number with what it counts under it, like a column in a table.
    private func figure(_ value: Int, label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Text(value, format: .number)
                .font(.title.weight(.bold))
                .monospacedDigit()
            Text(label)
                .font(.subheadline)
                .foregroundStyle(RecapViewConstants.secondaryInk)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    RecapOpeningPage(recap: PreviewSamples.yearRecap, played: true)
        .padding()
        .background(RecapViewConstants.ink)
}
