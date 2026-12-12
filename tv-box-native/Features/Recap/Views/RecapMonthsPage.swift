import Charts
import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxRecap

/// The busiest month and its episodes over a bar for every month, the busiest in the app's blue, growing in as the page plays.
struct RecapMonthsPage: View {
    let recap: YearRecap
    let played: Bool
    @Environment(\.dynamicTypeSize) private var typeSize
    /// The month's name grows with the text size like a large title, shrinking to fit one line if it must.
    @ScaledMetric(relativeTo: .largeTitle) private var monthSize = RecapViewConstants.monthSize
    private var calendar: Calendar { .localGregorian }

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingLarge) {
            if let busiest = recap.busiestMonth {
                let month = calendar.standaloneMonthSymbols[busiest - 1]
                let episodes = recap.episodesByMonth[busiest - 1]
                RecapStat(title: "Busiest Month", caption: Text("^[\(episodes) episode](inflect: true) that month."), played: played) {
                    Text(month)
                        .font(.system(size: monthSize, weight: .bold))
                        .tracking(RecapViewConstants.figureTracking)
                        .lineLimit(1)
                        .minimumScaleFactor(RecapViewConstants.minimumTextScale)
                        .recapReveal(played, order: RecapViewConstants.Beat.hero)
                }
            }
            chart
        }
    }

    private var chart: some View {
        Chart(months) { month in
            BarMark(x: .value("Month", month.start, unit: .month), y: .value("Episodes", played ? month.count : 0))
                .cornerRadius(RecapViewConstants.chartCornerRadius)
                .foregroundStyle(month.number == recap.busiestMonth ? Palette.accent : RecapViewConstants.mutedBar)
                .accessibilityLabel(Text(month.start, format: .dateTime.month(.wide)))
                .accessibilityValue(Text("^[\(month.count) episode](inflect: true)"))
        }
        .chartYScale(domain: 0...max(1, recap.episodesByMonth.max() ?? 1))
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks(values: .stride(by: .month, count: labelEvery)) { _ in
                AxisValueLabel(format: .dateTime.month(labelEvery == 1 ? .narrow : .abbreviated), centered: true)
                    .foregroundStyle(RecapViewConstants.secondaryInk)
            }
        }
        .frame(height: RecapViewConstants.chartHeight)
        .animation(RecapViewConstants.reveal, value: played)
    }

    /// Every month gets its initial, or each quarter's first month its short name at accessibility sizes, where twelve no longer fit.
    private var labelEvery: Int {
        typeSize.isAccessibilitySize ? RecapViewConstants.monthsPerQuarter : 1
    }

    /// Every month of the recap's year, from the first of the month.
    private var months: [RecapMonth] {
        recap.episodesByMonth.enumerated().compactMap { index, count in
            calendar.date(from: DateComponents(year: recap.year, month: index + 1))
                .map { RecapMonth(number: index + 1, start: $0, count: count) }
        }
    }
}

/// One month's bar.
private struct RecapMonth: Identifiable {
    let number: Int
    let start: Date
    let count: Int

    var id: Int { number }
}

#Preview {
    RecapMonthsPage(recap: PreviewSamples.yearRecap, played: true)
        .padding()
}
