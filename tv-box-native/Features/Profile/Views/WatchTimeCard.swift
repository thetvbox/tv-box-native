import Charts
import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// How long the member has watched: this year to start with, or another year or all time from the menu or the bars.
struct WatchTimeCard: View {
    let breakdown: WatchTimeBreakdown
    /// Opens Year in Review on a year; nil on someone else's profile.
    var openYearInReview: ((Int) -> Void)?
    /// The period picked, or nil until one is, which reads as this year.
    @State private var picked: WatchTimeScope?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            header
            figures
            footnote
            if breakdown.bars.count > 1 {
                chart
            }
            reviewLink
        }
        .padding(Metrics.spacingMedium)
        .profileCard()
        .sensoryFeedback(.selection, trigger: scope)
        .motionSensitiveAnimation(.snappy, value: scope)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.Profile.watchTime)
    }

    private var scope: WatchTimeScope {
        picked ?? .year(breakdown.currentYear)
    }

    private var selection: Binding<WatchTimeScope> {
        Binding { scope } set: { picked = $0 }
    }

    private var total: WatchTimeTotal {
        breakdown.total(for: scope)
    }

    /// The title and the period menu side by side, stacked once larger text would squeeze them.
    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                title
                Spacer()
                periodMenu
            }
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                title
                periodMenu
            }
        }
    }

    private var title: some View {
        Text("Watch Time")
            .textRole(.sectionTitle)
            .accessibilityAddTraits(.isHeader)
    }

    /// All Time first, then each year newest first, then Date Unknown, as the system's own menu.
    private var periodMenu: some View {
        Picker("Period", selection: selection) {
            Text("All Time").tag(WatchTimeScope.allTime)
            Section {
                ForEach(breakdown.years, id: \.scope) { year in
                    Text(name(of: year.scope)).tag(year.scope)
                }
            }
            if let unknown = breakdown.dateUnknown {
                Text("Date Unknown").tag(unknown.scope)
            }
        }
        .pickerStyle(.menu)
        .fixedSize()
        .accessibilityIdentifier(AccessibilityID.Profile.watchTimePeriod)
    }

    /// Episodes and hours, then days once there are two or more, rolling to the new numbers as the period changes.
    private var figures: some View {
        AdaptiveStack(
            regular: HStackLayout(alignment: .top, spacing: Metrics.spacingLarge),
            accessible: VStackLayout(alignment: .leading, spacing: Metrics.spacingSmall)
        ) {
            figure(total.episodes, unit: total.episodes == 1 ? "Episode" : "Episodes")
            figure(total.hours, unit: total.hours == 1 ? "Hour" : "Hours")
            if let days = total.days {
                figure(days, unit: "Days")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityIdentifier(AccessibilityID.Profile.watchTimeTotals)
    }

    private func figure(_ value: Int, unit: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Text(value, format: .number)
                .textRole(.statValue)
                .contentTransition(.numericText(value: Double(value)))
            Text(unit)
                .textRole(.statLabel)
                .foregroundStyle(Palette.secondaryText)
        }
    }

    /// One line on the period: a year's average day, when all time began, or what Date Unknown counts.
    private var footnote: some View {
        Group {
            switch scope {
            case let .year(year):
                if let minutes = breakdown.minutesADay(in: scope) {
                    Text("About \(Duration.seconds(minutes * DataLimits.secondsPerMinute), format: Self.averageDay) a day")
                } else if total.episodes == 0 {
                    Text("Nothing logged in \(String(year)) yet")
                } else {
                    Text("Less than a minute a day")
                }
            case .allTime:
                if let year = breakdown.firstYear { Text("Since \(String(year))") }
            case .dateUnknown:
                Text("Episodes marked watched without a date.")
            }
        }
        .textRole(.meta)
        .contentTransition(.numericText())
    }

    private static let averageDay = Duration.UnitsFormatStyle(allowedUnits: [.hours, .minutes], width: .wide)

    private var spoken: Text {
        let episodes = Text("^[\(total.episodes) episode](inflect: true)")
        let hours = Text("^[\(total.hours) hour](inflect: true)")
        guard let days = total.days else { return Text("\(Text(name(of: scope))): \(episodes), \(hours)") }
        return Text("\(Text(name(of: scope))): \(episodes), \(hours), \(days) days")
    }

    /// One slim bar per year with its hours on top, and a grey one for Date Unknown; the picked one stays bright while the rest fade.
    private var chart: some View {
        Chart(breakdown.bars, id: \.scope) { bar in
            BarMark(
                x: .value("Period", axisName(of: bar.scope)),
                y: .value("Minutes", max(bar.minutes, shortestBar)),
                width: labelsEveryBar ? .fixed(ProfileViewConstants.watchTimeBarWidth) : .automatic
            )
            .cornerRadius(ProfileViewConstants.watchTimeBarCorner)
            .foregroundStyle(bar.scope == .dateUnknown ? AnyShapeStyle(Palette.secondaryText) : AnyShapeStyle(Palette.accent.gradient))
            .opacity(isLit(bar) ? 1 : ProfileViewConstants.unselectedBarOpacity)
            .annotation(position: .top, spacing: Metrics.spacingTiny) {
                if labelsEveryBar || scope == bar.scope {
                    Text("\(bar.hours)h")
                        .font(.caption.weight(scope == bar.scope ? .bold : .medium))
                        .monospacedDigit()
                        .foregroundStyle(scope == bar.scope ? Color.primary : Palette.secondaryText)
                        .fixedSize()
                }
            }
            .accessibilityHidden(true)
        }
        .chartXAxis {
            AxisMarks { value in
                AxisValueLabel(collisionResolution: .greedy) {
                    if let name = value.as(String.self) {
                        let isPicked = name == axisName(of: scope)
                        Text(verbatim: name)
                            .fontWeight(isPicked ? .bold : .regular)
                            .foregroundStyle(isPicked ? Color.primary : Palette.secondaryText)
                    }
                }
            }
        }
        .chartYAxis(.hidden)
        .chartOverlay { proxy in
            GeometryReader { geometry in
                if let plotFrame = proxy.plotFrame {
                    let plot = geometry[plotFrame]
                    ForEach(breakdown.bars, id: \.scope) { bar in
                        column(bar, proxy: proxy, plot: plot)
                    }
                }
            }
        }
        .frame(height: typeSize.isAccessibilitySize ? ProfileViewConstants.watchTimeChartTallHeight : ProfileViewConstants.chartHeight)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Watch Time by Year"))
    }

    /// All Time lights every bar; a year or Date Unknown lights only its own.
    private func isLit(_ bar: WatchTimeTotal) -> Bool {
        scope == .allTime || scope == bar.scope
    }

    /// With few enough bars each one is slim and carries its hours; with more, only the picked one does.
    private var labelsEveryBar: Bool {
        breakdown.bars.count <= ProfileViewConstants.mostLabeledBars
    }

    /// The least a bar rises, so a year with an hour or two still shows beside one with hundreds.
    private var shortestBar: Int {
        let tallest = breakdown.bars.map(\.minutes).max() ?? 0
        return Int(Double(tallest) * ProfileViewConstants.shortestBarShare)
    }

    /// A tappable column the full height of a bar's slot, so short bars are as easy to pick as tall ones.
    private func column(_ bar: WatchTimeTotal, proxy: ChartProxy, plot: CGRect) -> some View {
        let center = proxy.position(forX: axisName(of: bar.scope)) ?? 0
        let width = plot.width / CGFloat(max(breakdown.bars.count, 1))
        let isSelected = scope == bar.scope
        return Button {
            picked = isSelected ? .allTime : bar.scope
        } label: {
            Color.clear
        }
        .buttonStyle(BarPressStyle())
        .frame(width: width, height: plot.height)
        .position(x: plot.minX + center, y: plot.midY)
        .accessibilityLabel(Text(name(of: bar.scope)))
        .accessibilityValue(Text("^[\(bar.hours) hour](inflect: true)"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityHint(Text("Shows this period's watch time."))
        .accessibilityIdentifier(AccessibilityID.Profile.watchTimeBar(identifier(of: bar.scope)))
    }

    /// Offers an earlier year's Year in Review on your own profile; this year's already has its own card above.
    @ViewBuilder private var reviewLink: some View {
        if case let .year(year) = scope, year != breakdown.currentYear, total.episodes > 0, let openYearInReview {
            Button {
                openYearInReview(year)
            } label: {
                Label("See \(String(year)) in Review", systemImage: ProfileViewConstants.Symbol.yearInReview)
            }
            .buttonStyle(ChipButtonStyle(isSelected: true))
            .accessibilityIdentifier(AccessibilityID.Profile.watchTimeReview)
            .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }

    private func name(of scope: WatchTimeScope) -> LocalizedStringKey {
        switch scope {
        case .allTime: "All Time"
        case let .year(year): "\(String(year))"
        case .dateUnknown: "Date Unknown"
        }
    }

    /// A bar's name for UI tests: the year, or date-unknown.
    private func identifier(of scope: WatchTimeScope) -> String {
        if case let .year(year) = scope { String(year) } else { AccessibilityID.Profile.dateUnknownBar }
    }

    /// A bar's label under the chart: the year, or Unknown for episodes without a date.
    private func axisName(of scope: WatchTimeScope) -> String {
        switch scope {
        case let .year(year): String(year)
        case .dateUnknown: String(localized: "Unknown")
        case .allTime: ""
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    NavigationStack {
        ScrollView {
            WatchTimeCard(breakdown: model.watchTime()) { _ in }
                .padding()
        }
        .background(Palette.groupedBackground)
    }
    .task { await model.load() }
}
