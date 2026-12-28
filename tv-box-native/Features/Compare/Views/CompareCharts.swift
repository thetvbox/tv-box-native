import Charts
import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// Who a chart mark belongs to, named the way the chart's legend shows it.
private struct ComparedPeople {
    let you = String(localized: "You")
    let them: String

    init(username: String) {
        them = "@\(username)"
    }

    var domain: [String] { [you, them] }
    var colors: [Color] { [Palette.accent, Palette.companion] }

    /// The charts' legend in the app's readable grey, since Charts draws its own too faint for small text.
    var legend: some View {
        LegendRow {
            ForEach(Array(zip(domain, colors)), id: \.0) { name, color in
                LegendEntry(name: Text(name), color: color)
            }
        }
        .font(.caption)
        .foregroundStyle(Palette.secondaryText)
    }
}

/// What each colour stands for, on one line, or one under another when long names or large text need it.
private struct LegendRow<Entries: View>: View {
    @ViewBuilder let entries: Entries

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Metrics.spacingMedium) { entries }
                .fixedSize()
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) { entries }
        }
    }
}

/// One colour's dot and name, side by side rather than in a label, which a list would space out for an icon column.
private struct LegendEntry: View {
    let name: Text
    let color: Color

    var body: some View {
        HStack(spacing: Metrics.spacingXSmall) {
            Circle().fill(color)
                .frame(width: CompareViewConstants.legendDot, height: CompareViewConstants.legendDot)
            name
        }
        .accessibilityElement(children: .combine)
    }
}

/// Each member's ratings at every half star as a share of everything they rated, side by side: yours, then theirs.
struct RatingsSideBySideChart: View {
    let comparison: RatingComparison
    private let people: ComparedPeople
    /// Taller at larger text sizes, so the star labels leave the bars room.
    @ScaledMetric(relativeTo: .caption) private var height = CompareViewConstants.chartHeight

    init(comparison: RatingComparison, them username: String) {
        self.comparison = comparison
        people = ComparedPeople(username: username)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            people.legend
                .accessibilityHidden(true)
            chart
        }
    }

    private var chart: some View {
        Chart {
            ForEach(comparison.mine.filled) { bucket in
                bar(bucket, total: total(comparison.mine), person: people.you, side: -1)
            }
            ForEach(comparison.theirs.filled) { bucket in
                bar(bucket, total: total(comparison.theirs), person: people.them, side: 1)
            }
        }
        .chartXScale(domain: CompareViewConstants.starDomain)
        .chartXAxis {
            AxisMarks(values: CompareViewConstants.axisStars) { value in
                AxisValueLabel {
                    if let stars = value.as(Double.self) { Text(stars, format: .number) }
                }
            }
        }
        .chartYAxis(.hidden)
        .chartForegroundStyleScale(domain: people.domain, range: people.colors)
        .chartLegend(.hidden)
        .frame(height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("How you rate"))
        .accessibilityValue(spoken)
    }

    /// Each person's average, since bars this narrow are too small to explore one by one.
    private var spoken: Text {
        let precision = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(1))
        let mine = comparison.mine.average.map { Text("You average \($0, format: precision) stars") } ?? Text("You haven't rated any")
        let theirs = comparison.theirs.average.map { Text("\(people.them) averages \($0, format: precision) stars") }
            ?? Text("\(people.them) hasn't rated any")
        return Text("\(mine), \(theirs)")
    }

    /// One person's bar at one rating, beside the other person's: a width ratio only works on a category axis, and stars are numbers.
    private func bar(_ bucket: RatingBucket, total: Int, person: String, side: Double) -> some ChartContent {
        let edge = bucket.rating + side * CompareViewConstants.barWidth
        return RectangleMark(
            xStart: .value("Rating", min(bucket.rating, edge)),
            xEnd: .value("Rating", max(bucket.rating, edge)),
            yStart: .value("Share", 0),
            yEnd: .value("Share", Double(bucket.shows.count) / Double(max(total, 1)))
        )
        .cornerRadius(CompareViewConstants.barCornerRadius)
        .foregroundStyle(by: .value("Person", person))
    }

    private func total(_ distribution: RatingDistribution) -> Int {
        distribution.buckets.reduce(0) { $0 + $1.shows.count }
    }
}

/// How many shows only you rated, both of you rated, and only they rated, as one bar split three ways.
struct OverlapChart: View {
    let comparison: RatingComparison
    let them: String

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            Chart(parts) { part in
                BarMark(x: .value("Shows", part.count), y: .value("Overlap", CompareViewConstants.overlapRow))
                    .foregroundStyle(part.color)
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .frame(height: CompareViewConstants.overlapHeight)
            .clipShape(.capsule)
            .accessibilityHidden(true)
            LegendRow { legend }
                .font(.subheadline)
        }
    }

    private var legend: some View {
        ForEach(parts) { part in
            LegendEntry(name: Text("\(part.label) \(Text(part.count, format: .number).bold())"), color: part.color)
        }
    }

    private var parts: [OverlapPart] {
        [
            OverlapPart(id: .onlyMine, label: Text("Only You"), count: comparison.onlyMine, color: Palette.accent),
            OverlapPart(id: .both, label: Text("Both"), count: comparison.shared.count, color: Palette.success),
            OverlapPart(id: .onlyTheirs, label: Text("Only @\(them)"), count: comparison.onlyTheirs, color: Palette.companion)
        ]
    }
}

/// One slice of the overlap bar.
private struct OverlapPart: Identifiable {
    enum Slice {
        case onlyMine, both, onlyTheirs
    }

    let id: Slice
    let label: Text
    let count: Int
    let color: Color
}

/// The genres you two rate most, as each person's share of their rated shows, side by side; left out until either has rated.
struct GenreSection: View {
    let model: CompareModel
    private let people: ComparedPeople
    /// About how tall a genre's row is, which the placeholder holds.
    @ScaledMetric(relativeTo: .caption) private var rowHeight = CompareViewConstants.genreRowHeight
    /// Room for "100%", so every bar ends in line.
    @ScaledMetric(relativeTo: .caption) private var numberWidth = CompareViewConstants.shareNumberWidth

    init(model: CompareModel, them username: String) {
        self.model = model
        people = ComparedPeople(username: username)
    }

    var body: some View {
        if model.genresPhase != .loaded || !model.genres.isEmpty {
            Section {
                if model.genresPhase == .loaded {
                    chart
                } else {
                    // The chart's own height, held while TMDB answers, so the shared shows below never jump.
                    Palette.quietFill
                        .frame(height: rowHeight * CompareViewConstants.placeholderGenreRows)
                        .clipShape(.rect(cornerRadius: Metrics.cardCornerRadius, style: .continuous))
                        .placeholderBreathing()
                        .accessibilityLabel(Text("Loading genres"))
                }
            } header: {
                SectionTitle("Genres")
            }
        }
    }

    /// A genre a row, its name over the two shares as the system's own bars, each with its number.
    private var chart: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
            people.legend
            ForEach(model.genres) { share in
                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                    Text(share.genre.name)
                        .font(.subheadline.weight(.semibold))
                    bar(share.mine, color: Palette.accent)
                    bar(share.theirs, color: Palette.companion)
                }
            }
        }
        .padding(.vertical, Metrics.spacingXSmall)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Genres"))
        .accessibilityValue(spoken)
    }

    private func bar(_ share: Double, color: Color) -> some View {
        HStack(spacing: Metrics.spacingSmall) {
            ProgressView(value: share)
                .tint(color)
            Text(share, format: Self.percent)
                .font(.caption)
                .foregroundStyle(Palette.secondaryText)
                .monospacedDigit()
                .frame(minWidth: numberWidth, alignment: .trailing)
        }
    }

    private static let percent = FloatingPointFormatStyle<Double>.Percent().precision(.fractionLength(0))

    /// Every genre with both people's shares, read as one sentence each.
    private var spoken: Text {
        let percent = Self.percent
        let lines = model.genres.map { share in
            let (mine, theirs) = (share.mine.formatted(percent), share.theirs.formatted(percent))
            return String(localized: "\(share.genre.name): you \(mine), \(people.them) \(theirs)")
        }
        return Text(lines.formatted(.list(type: .and)))
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.members
        .comparison(of: PreviewSamples.user.id, with: OfflineConstants.People.ada)
    ScrollView {
        if let comparison = model.comparison {
            RatingsSideBySideChart(comparison: comparison, them: "ada")
            OverlapChart(comparison: comparison, them: "ada")
        }
        List { GenreSection(model: model, them: "ada") }
            .frame(height: CompareViewConstants.chartHeight)
    }
    .padding()
    .task { await model.load() }
}
