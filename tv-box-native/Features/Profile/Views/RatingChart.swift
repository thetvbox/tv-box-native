import Charts
import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// How the member's ratings spread across half stars; dragging across the bars reads each one, and the shows behind it appear below.
struct RatingChart: View {
    let distribution: RatingDistribution
    let owner: ProfileOwner
    @State private var selection: Double?
    @State private var pinned: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            header
            // Every half star gets a faint slot so the spread reads at a glance; ratings in use fill theirs.
            Chart {
                ForEach(steps, id: \.self) { rating in
                    slot(rating)
                }
                ForEach(filled) { bucket in
                    bar(bucket)
                }
            }
            .chartXScale(domain: domain)
            .chartXAxis {
                AxisMarks(values: ProfileViewConstants.chartAxisStars) { value in
                    AxisValueLabel(collisionResolution: .greedy) {
                        if let stars = value.as(Double.self) {
                            Text(stars, format: .number)
                        }
                    }
                }
            }
            .chartYAxis(.hidden)
            .chartXSelection(value: $selection)
            .frame(height: ProfileViewConstants.chartHeight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Ratings"))
            .accessibilityValue(spokenReading)
            .accessibilityHint(Text("Swipe up or down to pick a rating and list its shows."))
            .accessibilityAdjustableAction(step)
            .accessibilityIdentifier(AccessibilityID.Profile.ratings)
            if let bucket = selected, !bucket.shows.isEmpty {
                shelf(bucket)
                    .transition(.opacity)
            }
        }
        .onChange(of: selection) { _, value in
            if let value { pinned = value }
        }
        .motionSensitiveAnimation(.snappy, value: selected?.rating)
        .sensoryFeedback(.selection, trigger: selected?.rating)
    }

    /// The title and the reading side by side, stacked once larger text would squeeze them.
    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                title
                Spacer()
                reading
                clearButton
            }
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                title
                HStack(alignment: .firstTextBaseline) {
                    reading
                    clearButton
                }
            }
        }
    }

    private var title: some View {
        Text("Ratings")
            .textRole(.sectionTitle)
            .accessibilityAddTraits(.isHeader)
    }

    private var reading: some View {
        spokenReading
            .font(.subheadline.weight(.semibold))
            .contentTransition(.numericText())
    }

    private var spokenReading: Text {
        if let bucket = selected {
            return Text("^[\(bucket.shows.count) show](inflect: true) at \(bucket.rating, format: .number) stars")
        }
        guard let average = distribution.average else { return Text(verbatim: "") }
        return Text("\(average, format: .number.precision(.fractionLength(1))) average")
    }

    /// Lets go of the picked rating, bringing back the average and every bar.
    @ViewBuilder private var clearButton: some View {
        if pinned != nil {
            Button("Clear Selection", systemImage: ProfileViewConstants.Symbol.clearSelection) {
                selection = nil
                pinned = nil
            }
            .labelStyle(.iconOnly)
            .foregroundStyle(Palette.secondaryText)
            .buttonStyle(.borderless)
            .accessibilityIdentifier(AccessibilityID.Profile.clearRating)
        }
    }

    /// VoiceOver's swipe up or down moves through the ratings in use.
    private func step(_ direction: AccessibilityAdjustmentDirection) {
        let ratings = filled.map(\.rating)
        guard !ratings.isEmpty else { return }
        let current = selected.flatMap { ratings.firstIndex(of: $0.rating) }
        let next: Int
        switch (direction, current) {
        case (.increment, let index?): next = min(index + 1, ratings.count - 1)
        case (.decrement, let index?): next = max(index - 1, 0)
        case (.decrement, nil): next = ratings.count - 1
        default: next = 0
        }
        pinned = ratings[next]
    }

    /// A rating's empty slot, as tall as the tallest bar, behind where its bar would be.
    private func slot(_ rating: Double) -> some ChartContent {
        RectangleMark(
            xStart: .value("Rating", rating - ProfileViewConstants.chartBarHalfWidth),
            xEnd: .value("Rating", rating + ProfileViewConstants.chartBarHalfWidth),
            yStart: .value("Shows", 0),
            yEnd: .value("Shows", tallest)
        )
        .cornerRadius(ProfileViewConstants.chartCornerRadius)
        .foregroundStyle(Palette.quietFill)
    }

    /// One rating's bar, spanning part of its half-star step; a width ratio only works on a category axis, and stars are numbers here.
    private func bar(_ bucket: RatingBucket) -> some ChartContent {
        let start = bucket.rating - ProfileViewConstants.chartBarHalfWidth
        let end = bucket.rating + ProfileViewConstants.chartBarHalfWidth
        let opacity = isHighlighted(bucket) ? 1 : ProfileViewConstants.chartMuted
        return RectangleMark(
            xStart: .value("Rating", start),
            xEnd: .value("Rating", end),
            yStart: .value("Shows", 0),
            yEnd: .value("Shows", bucket.shows.count)
        )
        .cornerRadius(ProfileViewConstants.chartCornerRadius)
        .foregroundStyle(Palette.accent.opacity(opacity))
        .accessibilityLabel(Text("\(bucket.rating, format: .number) stars"))
        .accessibilityValue(Text("^[\(bucket.shows.count) show](inflect: true)"))
    }

    private func shelf(_ bucket: RatingBucket) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: Metrics.spacingXSmall) {
                ForEach(bucket.shows) { rating in
                    let show = ShowRoute(id: rating.showID, name: rating.showName, posterPath: rating.showPosterPath)
                    NavigationLink(value: owner.route(for: show)) {
                        PosterImage(path: rating.showPosterPath, size: .w185)
                            .frame(width: ProfileViewConstants.shelfPosterWidth)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(rating.showName))
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    /// Every half star from the lowest rating to five.
    private var steps: [Double] {
        Array(stride(from: DataLimits.ratingStep, through: DataLimits.maximumRating, by: DataLimits.ratingStep))
    }

    /// The most shows at any one rating, the height of every slot.
    private var tallest: Int {
        filled.map(\.shows.count).max() ?? 1
    }

    /// The ratings that hold at least one show.
    private var filled: [RatingBucket] {
        distribution.buckets.filter { !$0.shows.isEmpty }
    }

    /// The rating with shows nearest where the finger is, or last was, on the chart.
    private var selected: RatingBucket? {
        guard let point = selection ?? pinned else { return nil }
        return filled.min { abs($0.rating - point) < abs($1.rating - point) }
    }

    private var domain: ClosedRange<Double> {
        let padding = ProfileViewConstants.chartDomainPadding
        return (DataLimits.ratingStep - padding)...(DataLimits.maximumRating + padding)
    }

    private func isHighlighted(_ bucket: RatingBucket) -> Bool {
        selected.map { $0.rating == bucket.rating } ?? true
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    let owner = PreviewSamples.owner
    NavigationStack {
        RatingChart(distribution: model.ratings, owner: owner)
            .padding()
    }
    .task { await model.load() }
}
