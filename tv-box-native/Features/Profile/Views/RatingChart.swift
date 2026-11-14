import Charts
import SwiftUI
import TVBoxCore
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
            // Only ratings in use get a bar; the fixed scale keeps each one over its star.
            Chart(distribution.buckets.filter { !$0.shows.isEmpty }) { bucket in
                bar(bucket)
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
            }
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                title
                reading
            }
        }
    }

    private var title: some View {
        SectionTitle("Ratings")
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder private var reading: some View {
        if let bucket = selected {
            Text("^[\(bucket.shows.count) show](inflect: true) at \(bucket.rating, format: .number) stars")
                .font(.subheadline.weight(.semibold))
                .contentTransition(.numericText())
        } else if let average = distribution.average {
            Text("\(average, format: .number.precision(.fractionLength(1))) average")
                .font(.subheadline.weight(.semibold))
        }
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

    /// The bucket nearest where the finger is, or last was, on the chart.
    private var selected: RatingBucket? {
        guard let point = selection ?? pinned else { return nil }
        return distribution.buckets.min { abs($0.rating - point) < abs($1.rating - point) }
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
    @Previewable @State var model = AppEnvironment(mode: .uiTest(.watching)).data.members.profile(for: AppUser.sample().id)
    let owner = ProfileOwner(member: MemberRoute(id: AppUser.sample().id, username: AppUser.sample().username), isYou: true)
    NavigationStack {
        RatingChart(distribution: model.ratings, owner: owner)
            .padding()
    }
    .task { await model.load() }
}
