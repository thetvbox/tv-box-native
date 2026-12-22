import SwiftUI
import TVBoxDesignSystem
import TVBoxRecap

/// The shared image: the year's headline numbers in white on near-black with the app's blue, story-shaped at a fixed text size.
struct RecapShareCard: View {
    let recap: YearRecap

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
            Label {
                Text("TV Box")
            } icon: {
                AppMark(size: RecapViewConstants.shareCardMarkSize)
            }
            .font(.headline)
            Spacer()
            Text(recap.year, format: .number.grouping(.never))
                .font(.system(size: RecapViewConstants.shareCardYearSize, weight: .bold))
                .tracking(RecapViewConstants.figureTracking)
                .lineLimit(1)
                .minimumScaleFactor(RecapViewConstants.minimumTextScale)
            Text("My year in TV")
                .font(.title2.weight(.semibold))
            Spacer()
            Grid(alignment: .leading, horizontalSpacing: Metrics.spacingExtraLarge, verticalSpacing: Metrics.spacingMedium) {
                GridRow {
                    stat(recap.episodesWatched, "Episodes")
                    // Episodes without lengths leave no hours to count, so the card shows how many shows instead.
                    if recap.hoursWatched > 0 {
                        stat(recap.hoursWatched, "Hours")
                    } else {
                        stat(recap.showsWatched, "Shows")
                    }
                }
                GridRow {
                    stat(recap.finished.count, "Finished")
                    stat(recap.ratings.count, "Rated")
                }
            }
            if let top = recap.topShows.first {
                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                    Text("Most Watched")
                        .font(.subheadline.weight(.bold))
                        .textCase(.uppercase)
                        .foregroundStyle(Palette.accent)
                    Text(top.name)
                        .font(.title3.weight(.bold))
                        .lineLimit(RecapViewConstants.shareCardNameLines)
                        .minimumScaleFactor(RecapViewConstants.minimumTextScale)
                }
                .padding(.top, Metrics.spacingXSmall)
            }
        }
        .foregroundStyle(.white)
        .padding(Metrics.spacingExtraLarge)
        .frame(width: RecapViewConstants.shareCardWidth, height: RecapViewConstants.shareCardHeight, alignment: .leading)
        .background(RecapViewConstants.ink)
        .environment(\.colorScheme, .dark)
        .environment(\.dynamicTypeSize, .large)
    }

    private func stat(_ value: Int, _ title: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Text(value, format: .number)
                .font(.title.weight(.bold))
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(RecapViewConstants.secondaryInk)
        }
    }
}

#Preview {
    RecapShareCard(recap: PreviewSamples.yearRecap)
}
