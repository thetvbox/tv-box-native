import Charts
import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// How the member's ratings spread across half stars, like a histogram in Health; tapping a bar opens the shows rated that.
struct RatingChart: View {
    let distribution: RatingDistribution
    let owner: ProfileOwner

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
            .chartOverlay { proxy in
                GeometryReader { geometry in
                    if let plotFrame = proxy.plotFrame {
                        let plot = geometry[plotFrame]
                        ForEach(filled) { bucket in
                            link(bucket, proxy: proxy, plot: plot)
                        }
                    }
                }
            }
            .frame(height: ProfileViewConstants.chartHeight)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Ratings"))
            .accessibilityIdentifier(AccessibilityID.Profile.ratings)
        }
    }

    /// The title and the average side by side, stacked once larger text would squeeze them.
    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                title
                Spacer()
                average
            }
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                title
                average
            }
        }
    }

    private var title: some View {
        Text("Ratings")
            .textRole(.sectionTitle)
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder private var average: some View {
        if let average = distribution.average {
            Text("\(average, format: .number.precision(.fractionLength(1))) average")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.secondaryText)
                .contentTransition(.numericText())
        }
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
        .accessibilityHidden(true)
    }

    /// One rating's bar, spanning part of its half-star step; a width ratio only works on a category axis, and stars are numbers here.
    private func bar(_ bucket: RatingBucket) -> some ChartContent {
        RectangleMark(
            xStart: .value("Rating", bucket.rating - ProfileViewConstants.chartBarHalfWidth),
            xEnd: .value("Rating", bucket.rating + ProfileViewConstants.chartBarHalfWidth),
            yStart: .value("Shows", 0),
            yEnd: .value("Shows", bucket.shows.count)
        )
        .cornerRadius(ProfileViewConstants.chartCornerRadius)
        .foregroundStyle(Palette.accent.gradient)
        .accessibilityHidden(true)
    }

    /// A tappable column over a bar and its slot, so the whole height of a rating opens its shows, not just the filled part.
    private func link(_ bucket: RatingBucket, proxy: ChartProxy, plot: CGRect) -> some View {
        let start = proxy.position(forX: bucket.rating - ProfileViewConstants.chartBarHalfWidth) ?? 0
        let end = proxy.position(forX: bucket.rating + ProfileViewConstants.chartBarHalfWidth) ?? 0
        let center = proxy.position(forX: bucket.rating) ?? 0
        return NavigationLink(value: PeopleRoute.ratings(owner.member, bucket.rating)) {
            Color.clear
        }
        .buttonStyle(BarPressStyle())
        .frame(width: max(end - start, 0), height: plot.height)
        .position(x: plot.minX + center, y: plot.midY)
        .accessibilityLabel(Text("\(bucket.rating, format: .number) stars"))
        .accessibilityValue(Text("^[\(bucket.shows.count) show](inflect: true)"))
        .accessibilityHint(Text("Lists the shows rated this."))
        .accessibilityIdentifier(AccessibilityID.Profile.ratingBar(bucket.rating))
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

    private var domain: ClosedRange<Double> {
        let padding = ProfileViewConstants.chartDomainPadding
        return (DataLimits.ratingStep - padding)...(DataLimits.maximumRating + padding)
    }
}

/// Lights a bar's column while a finger is on it, the way a cell highlights before it opens.
private struct BarPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                Palette.accent.opacity(configuration.isPressed ? ProfileViewConstants.barPressOpacity : 0),
                in: .rect(cornerRadius: ProfileViewConstants.chartCornerRadius)
            )
            .contentShape(.rect)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    NavigationStack {
        RatingChart(distribution: model.ratings, owner: PreviewSamples.owner)
            .padding()
    }
    .task { await model.load() }
}
