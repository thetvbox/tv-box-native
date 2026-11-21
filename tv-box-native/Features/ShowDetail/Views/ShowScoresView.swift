import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The member's own star rating, then the group's average and the critics' scores side by side.
struct ShowScoresView: View {
    let model: ShowDetailModel

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
            VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
                SectionTitle("Your Rating")
                    .font(.subheadline.weight(.semibold))
                StarRatingControl(label: Text("Your rating"), rating: model.myRating) { rating in
                    Task { await model.rate(rating) }
                }
                .accessibilityIdentifier(AccessibilityID.ShowDetail.rating)
            }
            if !scores.isEmpty {
                AdaptiveStack(regular: HStackLayout(alignment: .top, spacing: Metrics.spacingLarge)) { scoreViews }
            }
        }
    }

    private var scoreViews: some View {
        ForEach(scores, id: \.source) { score in
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(score.value)
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                Text(score.source)
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(score.spoken))
        }
    }

    private var scores: [Score] {
        var scores: [Score] = []
        if let group = model.groupRating {
            let average = group.average.formatted(.number.precision(.fractionLength(ShowDetailViewConstants.ratingFractionDigits)))
            let source = AttributedString(localized: "Group · ^[\(group.count) rating](inflect: true)")
            let spoken = AttributedString(localized: "Group rating, \(average) stars from ^[\(group.count) rating](inflect: true)")
            scores.append(Score(value: "\(average)★", source: String(source.characters), spoken: String(spoken.characters)))
        }
        if let imdb = model.externalRatings?.imdbRating {
            let value = imdb.formatted(.number.precision(.fractionLength(ShowDetailViewConstants.ratingFractionDigits)))
            let spoken = String(localized: "IMDb rating, \(value) out of 10")
            scores.append(Score(value: value, source: String(localized: "IMDb"), spoken: spoken))
        }
        if let tomatoes = model.externalRatings?.rottenTomatoesScore {
            let spoken = String(localized: "Rotten Tomatoes, \(tomatoes) percent")
            scores.append(Score(value: "\(tomatoes)%", source: String(localized: "Rotten Tomatoes"), spoken: spoken))
        }
        return scores
    }
}

/// One score, who gave it, and both read out in full for VoiceOver.
private struct Score {
    let value: String
    let source: String
    let spoken: String
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    ShowScoresView(model: model)
        .padding()
    .task { await model.load() }
}
