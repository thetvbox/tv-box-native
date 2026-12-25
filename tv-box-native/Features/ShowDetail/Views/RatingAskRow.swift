import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// Asks for stars while it's fresh, right under the finale: for the season just finished, or for the whole show once it's all watched.
struct RatingAskRow: View {
    let model: ShowDetailModel
    let ask: RatingAsk

    var body: some View {
        VStack(spacing: 0) {
            Divider()
                .padding(.bottom, Metrics.spacingSmall)
            question
                .textRole(.rowTitle)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            stars
            if ask == .show, let estimate = model.estimatedRating {
                EstimateNote(estimate: estimate)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var question: Text {
        switch ask {
        case .show: Text("How was \(model.show?.name ?? "")?")
        case let .season(number): Text("How was Season \(number)?")
        }
    }

    @ViewBuilder private var stars: some View {
        switch ask {
        case .show:
            StarRatingControl(
                label: Text("Your rating"), rating: model.myRating, estimate: model.estimatedRating?.average, font: .title
            ) { rating in
                Task { await model.rate(rating) }
            }
            .accessibilityIdentifier(AccessibilityID.ShowDetail.rating)
        case let .season(number):
            StarRatingControl(label: Text("Rate Season \(number)"), rating: nil, font: .title) { rating in
                Task { await model.rateSeason(number, rating: rating) }
            }
            .accessibilityIdentifier(AccessibilityID.ShowDetail.ratingAsk)
        }
    }
}

/// Says the grey stars are the average of the member's seasons, and that a tap makes the rating theirs.
struct EstimateNote: View {
    let estimate: EstimatedRating

    var body: some View {
        Text("From your ^[\(estimate.seasonCount) season rating](inflect: true). Tap to rate the whole show.")
            .textRole(.meta)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(AccessibilityID.ShowDetail.estimatedRating)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    RatingAskRow(model: model, ask: .season(1))
        .padding()
        .task { await model.load() }
}
