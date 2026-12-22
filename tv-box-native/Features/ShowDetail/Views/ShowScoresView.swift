import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The member's own star rating, or an estimate from their seasons, then the group's average and the critics' scores, each opening more.
struct ShowScoresView: View {
    let model: ShowDetailModel
    @State private var showingRatings = false
    /// Grows with the text, so big scores take fewer columns instead of breaking mid-word.
    @ScaledMetric(relativeTo: .title2) private var scoreWidth = ShowDetailViewConstants.scoreCellMinimumWidth

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
            VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
                Text("Your Rating")
                    .textRole(.rowDetail)
                StarRatingControl(label: Text("Your rating"), rating: model.myRating, estimate: model.estimatedRating?.average) { rating in
                    Task { await model.rate(rating) }
                }
                .accessibilityIdentifier(AccessibilityID.ShowDetail.rating)
                if let estimate = model.estimatedRating {
                    estimateNote(estimate)
                }
            }
            .padding(Metrics.spacingMedium)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.quietFill, in: .rect(cornerRadius: ShowDetailViewConstants.nextCardCornerRadius, style: .continuous))
            if !model.scoresSettled {
                // Holds the scores' place while they load, so the episodes below don't jump down when they land.
                TileGrid(minimumWidth: ShowDetailViewConstants.scoreCellMinimumWidth, spacing: Metrics.spacingXSmall) {
                    ForEach(0..<ShowDetailViewConstants.placeholderScores, id: \.self) { _ in
                        ScoreCell(
                            value: ShowDetailViewConstants.placeholderScore, source: String(localized: "Your Group"),
                            symbol: ShowDetailViewConstants.Symbol.disclosure
                        )
                    }
                }
                .redacted(reason: .placeholder)
                .placeholderBreathing()
                .accessibilityHidden(true)
            } else if model.groupRating != nil || model.externalRatings?.imdbRating != nil
                        || model.externalRatings?.rottenTomatoesScore != nil {
                TileGrid(minimumWidth: scoreWidth, spacing: Metrics.spacingXSmall) { scores }
            }
            if !model.friendRatings.isEmpty {
                FriendsWhoRated(ratings: model.friendRatings) { showingRatings = true }
            }
        }
        .motionSensitiveAnimation(.snappy, value: model.scoresSettled)
        .motionSensitiveAnimation(.snappy, value: model.friendRatings.count)
        .sheet(isPresented: $showingRatings) {
            MemberRatingsSheet(title: "Group Ratings", ratings: model.memberRatings())
        }
    }

    private func estimateNote(_ estimate: EstimatedRating) -> some View {
        let average = estimate.average.formatted(.number.precision(.fractionLength(ShowDetailViewConstants.ratingFractionDigits)))
        return Text("About \(average) stars from ^[\(estimate.seasonCount) season rating](inflect: true). Rate the show to make it yours.")
            .textRole(.meta)
            .accessibilityIdentifier(AccessibilityID.ShowDetail.estimatedRating)
    }

    @ViewBuilder private var scores: some View {
        if let group = model.groupRating {
            let average = group.average.formatted(.number.precision(.fractionLength(ShowDetailViewConstants.ratingFractionDigits)))
            Button { showingRatings = true } label: {
                ScoreCell(value: "\(average)★", source: String(localized: "Your Group"), symbol: ShowDetailViewConstants.Symbol.disclosure)
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(Text("Group rating, \(average) stars from ^[\(group.count) rating](inflect: true)"))
            .accessibilityHint(Text("Shows who rated it."))
            .accessibilityIdentifier(AccessibilityID.ShowDetail.groupScore)
        }
        if let imdb = model.externalRatings?.imdbRating, let url = model.imdbURL {
            let value = imdb.formatted(.number.precision(.fractionLength(ShowDetailViewConstants.ratingFractionDigits)))
            score(value: value, source: String(localized: "IMDb"), url: url)
                .accessibilityLabel(Text("IMDb rating, \(value) out of 10"))
                .accessibilityIdentifier(AccessibilityID.ShowDetail.imdb)
        }
        if let tomatoes = model.externalRatings?.rottenTomatoesScore, let url = model.rottenTomatoesURL {
            score(value: "\(tomatoes)%", source: String(localized: "Rotten Tomatoes"), url: url)
                .accessibilityLabel(Text("Rotten Tomatoes, \(tomatoes) percent"))
                .accessibilityIdentifier(AccessibilityID.ShowDetail.rottenTomatoes)
        }
    }

    /// A critic's score that opens its site.
    private func score(value: String, source: String, url: URL) -> some View {
        Link(destination: url) {
            ScoreCell(value: value, source: source, symbol: ShowDetailViewConstants.Symbol.externalLink)
        }
        .buttonStyle(.pressable)
        .accessibilityHint(Text("Opens \(source)."))
    }
}

/// A score over who gave it on a card like a season's, with a glyph saying a tap opens more.
private struct ScoreCell: View {
    let value: String
    let source: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text(verbatim: value)
                    .textRole(.statValue)
                    .fixedSize()
                Spacer(minLength: 0)
                Image(systemName: symbol)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Palette.secondaryText)
            }
            Text(verbatim: source)
                .textRole(.meta)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Metrics.spacingSmall)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Palette.quietFill, in: .rect(cornerRadius: ShowDetailViewConstants.seasonCellCornerRadius, style: .continuous))
        .contentShape(.rect(cornerRadius: ShowDetailViewConstants.seasonCellCornerRadius, style: .continuous))
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    ShowScoresView(model: model)
        .padding()
        .task { await model.load() }
}
