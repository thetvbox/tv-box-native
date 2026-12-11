import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxRecap

/// A show on a ranked page: its place, poster, name, and how many episodes or rewatches, stacked at accessibility text sizes.
struct RecapShowRow<Detail: View>: View {
    let show: RecapShow
    var rank: Int?
    @ViewBuilder let detail: Detail

    var body: some View {
        AdaptiveStack {
            if let rank {
                Text(rank, format: .number)
                    .font(.title.weight(.bold))
                    .foregroundStyle(RecapViewConstants.secondaryInk)
                    .monospacedDigit()
            }
            PosterImage(path: show.posterPath, size: .w185, compact: true)
                .frame(width: RecapViewConstants.rowPosterWidth)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(show.name)
                    .font(.headline)
                detail
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(RecapViewConstants.secondaryInk)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    RecapShowRow(show: RecapShow(id: 1, name: "Severance", posterPath: nil, count: 18), rank: 1) {
        Text(verbatim: "18 episodes")
    }
}
