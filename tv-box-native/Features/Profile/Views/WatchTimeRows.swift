import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// What else takes as long as the hours watched, a different thing with each tap.
struct WatchTimeComparisonRow: View {
    let minutes: Int
    @State private var index = 0

    var body: some View {
        let comparisons = WatchTimeComparison.fitting(minutes)
        if !comparisons.isEmpty {
            let comparison = comparisons[index % comparisons.count]
            Divider()
            Button { index += 1 } label: {
                AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall)) {
                    Image(systemName: comparison.kind.symbol)
                        .font(.title3)
                        .foregroundStyle(Palette.secondaryText)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(minWidth: ProfileViewConstants.rowPosterWidth)
                    comparison.text
                        .textRole(.rowDetail)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentTransition(.opacity)
                    if comparisons.count > 1 {
                        Image(systemName: ProfileViewConstants.Symbol.shuffle)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Palette.secondaryText)
                            .symbolEffect(.bounce, value: index)
                    }
                }
                .frame(minHeight: Metrics.minimumTapTarget)
                .contentShape(.rect)
            }
            .buttonStyle(.pressable)
            .sensoryFeedback(.selection, trigger: index)
            .motionSensitiveAnimation(.snappy, value: index)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(comparison.text)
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
        NavigationLink(value: owner.route(for: ShowRoute(id: top.show.id, name: top.show.name, posterPath: top.show.posterPath))) {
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
                Image(systemName: ProfileViewConstants.Symbol.disclosure)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.secondaryText)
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
            HStack(spacing: Metrics.spacingSmall) {
                Image(systemName: ProfileViewConstants.Symbol.yearInReview)
                    .font(.title3)
                    .foregroundStyle(Palette.accent)
                    .frame(minWidth: ProfileViewConstants.rowPosterWidth)
                    .accessibilityHidden(true)
                // One text for both lines, so VoiceOver reads exactly what shows.
                Text("\(title)\n\(detail)")
                    .lineSpacing(Metrics.spacingTiny)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: ProfileViewConstants.Symbol.disclosure)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.secondaryText)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: Metrics.minimumTapTarget)
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .matchedTransitionSource(id: RecapViewConstants.rowTransitionID, in: link.zoom)
        .accessibilityIdentifier(AccessibilityID.Profile.watchTimeReview)
    }

    private var title: Text {
        Text("Your \(year, format: .number.grouping(.never)) in TV").font(.body.weight(.semibold)).foregroundStyle(Color.primary)
    }

    private var detail: Text {
        Text(isSoFar ? "Year in Review, so far" : "Year in Review").font(.subheadline).foregroundStyle(Palette.secondaryText)
    }
}

#Preview {
    @Previewable @Namespace var zoom
    let show = ShowRef(id: 1, name: "Severance", posterPath: nil)
    NavigationStack {
        VStack {
            WatchTimeComparisonRow(minutes: 7_920)
            MostWatchedRow(top: MostWatchedShow(show: show, minutes: 900), owner: PreviewSamples.owner)
            YearInReviewRow(year: 2026, isSoFar: true, link: YearInReviewLink(featured: nil, zoom: zoom) { _ in })
        }
        .padding()
    }
}
