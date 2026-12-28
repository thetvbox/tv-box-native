import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// What else takes as long as the hours watched, a different thing with each tap.
struct WatchTimeComparisonRow: View {
    let deck: WatchTimeDeck
    /// The comparisons shown this round, the last of them on screen.
    @State private var seen: [String] = []

    var body: some View {
        if let comparison = deck.shown(seen: seen), let line = WatchTimeLines.line(named: comparison.name) {
            let text = line.text(comparison.count)
            Divider()
            Button { seen = deck.advanced(from: seen) } label: {
                AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall)) {
                    Image(systemName: line.symbol)
                        .font(.title3)
                        .foregroundStyle(Palette.secondaryText)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(minWidth: ProfileViewConstants.rowPosterWidth)
                    text
                        .textRole(.rowDetail)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentTransition(.opacity)
                    if deck.comparisons.count > 1 {
                        Image(systemName: ProfileViewConstants.Symbol.shuffle)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Palette.secondaryText)
                            .symbolEffect(.bounce, value: seen)
                    }
                }
                .frame(minHeight: Metrics.minimumTapTarget)
                .contentShape(.rect)
            }
            .buttonStyle(.pressable)
            .sensoryFeedback(.selection, trigger: seen) { old, _ in !old.isEmpty }
            .motionSensitiveAnimation(.snappy, value: seen)
            // Holds on to the first one, so a better match found while it's being read waits for a tap.
            .onAppear { if seen.isEmpty { seen = [comparison.name] } }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
            .accessibilityHint(Text("Shows another comparison."))
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier(AccessibilityID.Profile.watchTimeComparison)
        }
    }
}

/// The show most of the time went to, laid out like a line of the diary and opening the show's page.
struct MostWatchedRow: View {
    let top: MostWatchedShow
    let owner: ProfileOwner

    var body: some View {
        Divider()
        NavigationLink(value: owner.route(for: ShowRoute(top.show))) {
            HStack(spacing: Metrics.spacingSmall) {
                PosterImage(path: top.show.posterPath, size: .w154, compact: true)
                    .frame(width: ProfileViewConstants.rowPosterWidth)
                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                    Text(verbatim: top.show.name)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.primary)
                        .multilineTextAlignment(.leading)
                    Text("Most watched · ^[\(top.hours) hour](inflect: true)")
                        .textRole(.rowDetail)
                        .multilineTextAlignment(.leading)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                DisclosureChevron()
            }
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Most watched, \(top.show.name), ^[\(top.hours) hour](inflect: true)"))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(AccessibilityID.Profile.watchTimeTopShow)
    }
}

/// How Watch Time opens Year in Review on a year.
struct YearInReviewLink {
    /// The year whose card is on the page now, in December and January, which needs no second way in.
    let featured: Int?
    let zoom: Namespace.ID
    let open: (Int) -> Void
}

/// A year's review, laid out like the show above it and zooming open into the full review.
struct YearInReviewRow: View {
    let year: Int
    /// Whether the year is still going, so its review says so rather than reading as finished.
    let isSoFar: Bool
    let link: YearInReviewLink

    var body: some View {
        Divider()
        Button { link.open(year) } label: {
            LinkRowLabel(
                symbol: ProfileViewConstants.Symbol.yearInReview,
                title: Text("Your \(year, format: .number.grouping(.never)) in TV").font(.body.weight(.semibold)),
                detail: Text(isSoFar ? "Year in Review, so far" : "Year in Review").font(.subheadline),
                symbolWidth: ProfileViewConstants.rowPosterWidth
            )
        }
        .buttonStyle(.pressable)
        .matchedTransitionSource(id: RecapViewConstants.rowTransitionID, in: link.zoom)
        .accessibilityIdentifier(AccessibilityID.Profile.watchTimeReview)
    }
}

#Preview {
    @Previewable @Namespace var zoom
    let show = ShowRef(id: 1, name: "Severance", posterPath: nil)
    let deck = WatchTimeDeck(
        minutes: 7_920, activities: WatchTimeLines.activities, picks: [], member: PreviewSamples.owner.member.id, day: .now
    )
    NavigationStack {
        VStack {
            WatchTimeComparisonRow(deck: deck)
            MostWatchedRow(top: MostWatchedShow(show: show, minutes: 900), owner: PreviewSamples.owner)
            YearInReviewRow(year: 2026, isSoFar: true, link: YearInReviewLink(featured: nil, zoom: zoom) { _ in })
        }
        .padding()
    }
}
