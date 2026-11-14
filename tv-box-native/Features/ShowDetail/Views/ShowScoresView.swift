import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The member's own star rating, then the group's average and the critics' scores side by side.
struct ShowScoresView: View {
    let model: ShowDetailModel
    @Environment(\.dynamicTypeSize) private var typeSize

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
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: Metrics.spacingSmall) { scoreViews }
                } else {
                    HStack(alignment: .top, spacing: Metrics.spacingLarge) { scoreViews }
                }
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
            .accessibilityElement(children: .combine)
        }
    }

    private var scores: [Score] {
        var scores: [Score] = []
        if let group = model.groupRating {
            let average = group.average.formatted(.number.precision(.fractionLength(ShowDetailViewConstants.ratingFractionDigits)))
            let source = AttributedString(localized: "Group · ^[\(group.count) rating](inflect: true)")
            scores.append(Score(value: "\(average)★", source: String(source.characters)))
        }
        if let imdb = model.externalRatings?.imdbRating {
            let value = imdb.formatted(.number.precision(.fractionLength(ShowDetailViewConstants.ratingFractionDigits)))
            scores.append(Score(value: value, source: String(localized: "IMDb")))
        }
        if let tomatoes = model.externalRatings?.rottenTomatoesScore {
            scores.append(Score(value: "\(tomatoes)%", source: String(localized: "Rotten Tomatoes")))
        }
        return scores
    }
}

/// One score and who gave it.
private struct Score {
    let value: String
    let source: String
}

#Preview {
    @Previewable @State var model = ShowDetailModel(
        showID: OfflineConstants.Watching.severance,
        user: AppUser.sample(),
        library: AppEnvironment(mode: .uiTest(.watching)).data.members.library(for: AppUser.sample().id),
        services: AppEnvironment(mode: .uiTest(.watching)).data.showDetail
    )
    ShowScoresView(model: model)
        .padding()
    .task { await model.load() }
}
