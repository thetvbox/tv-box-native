import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The member's own star rating, or an estimate from their seasons, then the group's average and the critics' scores, each opening more.
struct ShowScoresView: View {
    let model: ShowDetailModel
    @State private var showingRatings = false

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
            if !model.scoresSettled {
                // Holds the scores' place while they load, so the episodes below don't jump down when they land.
                let symbol = ShowDetailViewConstants.Symbol.disclosure
                ScoreCell(value: ShowDetailViewConstants.placeholderScore, source: String(localized: "Group"), symbol: symbol)
                    .redacted(reason: .placeholder)
                    .placeholderBreathing()
                    .accessibilityHidden(true)
            } else if model.groupRating != nil || model.externalRatings?.imdbRating != nil
                        || model.externalRatings?.rottenTomatoesScore != nil {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: Metrics.spacingLarge) { scores }
                    FlowLayout(spacing: Metrics.spacingMedium) { scores }
                }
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
                ScoreCell(value: "\(average)★", source: groupSource(group), symbol: ShowDetailViewConstants.Symbol.disclosure)
            }
            .buttonStyle(.plain)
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
        .buttonStyle(.plain)
        .accessibilityHint(Text("Opens \(source)."))
    }

    private func groupSource(_ group: GroupRating) -> String {
        String(AttributedString(localized: "Group · ^[\(group.count) rating](inflect: true)").characters)
    }
}

/// A score over who gave it, with a glyph saying a tap opens more.
private struct ScoreCell: View {
    let value: String
    let source: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Text(verbatim: value)
                .textRole(.statValue)
            HStack(spacing: Metrics.spacingTiny) {
                Text(verbatim: source)
                Image(systemName: symbol)
                    .imageScale(.small)
                    .fontWeight(.semibold)
            }
            .textRole(.meta)
        }
        .contentShape(.rect)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    ShowScoresView(model: model)
        .padding()
        .task { await model.load() }
}
