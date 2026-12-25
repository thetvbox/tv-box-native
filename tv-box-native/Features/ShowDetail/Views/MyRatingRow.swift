import SwiftUI
import TVBoxDesignSystem
import TVBoxShowDetail

/// The member's own stars for the show on one line, or an estimate from their seasons until they rate it.
struct MyRatingRow: View {
    let model: ShowDetailModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall)) {
                Text("Your Rating")
                    .textRole(.rowTitle)
                    .frame(maxWidth: .infinity, alignment: .leading)
                StarRatingControl(label: Text("Your rating"), rating: model.myRating, estimate: model.estimatedRating?.average) { rating in
                    Task { await model.rate(rating) }
                }
                .accessibilityIdentifier(AccessibilityID.ShowDetail.rating)
            }
            if let estimate = model.estimatedRating {
                Text("Estimated from ^[\(estimate.seasonCount) season rating](inflect: true)")
                    .textRole(.meta)
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.estimatedRating)
            }
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    MyRatingRow(model: model)
        .padding()
        .task { await model.load() }
}
