import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// How long the member has watched: the hours, the months behind them, what else takes that long, and the show most of it went to.
struct WatchTimeCard: View {
    let breakdown: WatchTimeBreakdown
    let owner: ProfileOwner
    /// The comparisons that suit the shows watched longest, which come first.
    var picks: [String] = []
    /// The day it is, since the comparisons come in a new order each day.
    var day = Date.now
    /// How the card opens Year in Review; nil on someone else's profile.
    var review: YearInReviewLink?
    /// The period picked, or nil until one is, which reads as this year.
    @State private var picked: WatchTimeScope?
    /// The month whose hours show under the bars, by its bar; nil for the busiest.
    @State private var pickedMonth: String?
    /// The number on screen, which rolls up from none as the card first appears.
    @State private var shownFigure = 0
    @ScaledMetric(relativeTo: .largeTitle) private var heroSize = ProfileViewConstants.heroSize

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            VStack(alignment: .leading, spacing: 0) {
                header
                figures
            }
            chart
            WatchTimeComparisonRow(deck: WatchTimeDeck(
                minutes: total.minutes, activities: WatchTimeLines.activities, picks: picks, member: owner.member.id, day: day
            ))
                .id(scope)
            if let top = breakdown.mostWatched(in: scope) {
                MostWatchedRow(top: top, owner: owner)
            }
            reviewRow
        }
        .padding(Metrics.spacingMedium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardBackground()
        .sensoryFeedback(.selection, trigger: scope)
        .motionSensitiveAnimation(.snappy, value: scope)
        .motionSensitiveAnimation(.smooth(duration: ProfileViewConstants.heroRollSeconds), value: shownFigure)
        .onChange(of: total, initial: true) {
            shownFigure = figure
            pickedMonth = nil
        }
        .accessibilityElement(children: .contain)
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

    /// Under an hour, or with no lengths known, the episodes say more than a zero would.
    private var countsEpisodes: Bool {
        total.hours == 0 && total.episodes > 0
    }

    private var figure: Int {
        countsEpisodes ? total.episodes : total.hours
    }

    private var unit: LocalizedStringKey {
        if countsEpisodes { return figure == 1 ? "episode" : "episodes" }
        return figure == 1 ? "hour" : "hours"
    }

    /// The title and the period menu side by side, wrapping once larger text needs the room.
    private var header: some View {
        AdaptiveStack(
            regular: HStackLayout(), accessible: VStackLayout(alignment: .leading, spacing: Metrics.spacingTiny)
        ) {
            Text("Watch Time")
                .textRole(.sectionTitle)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            periodMenu
        }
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
        // The system pads a menu's label, which would stop it short of the edge the bars reach.
        .padding(.trailing, -Metrics.spacingXSmall)
        .accessibilityIdentifier(AccessibilityID.Profile.watchTimePeriod)
    }

    /// The hours, the card's one large number, over the episodes and the average day.
    private var figures: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: Metrics.spacingBullet) {
                Text(shownFigure, format: .number)
                    .font(.system(size: heroSize, weight: .bold, design: .rounded))
                    .contentTransition(.numericText(value: Double(shownFigure)))
                Text(unit)
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundStyle(Palette.secondaryText)
            }
            .lineLimit(1)
            .minimumScaleFactor(ProfileViewConstants.smallestLabelScale)
            .fixedSize(horizontal: false, vertical: true)
            footnote
                .textRole(.rowDetail)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.numericText())
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityIdentifier(AccessibilityID.Profile.watchTimeTotals)
    }

    /// The episodes behind the hours, with a year's average day, when all time began, or what Date Unknown counts.
    private var footnote: Text {
        let episodes = Text("^[\(total.episodes) episode](inflect: true)")
        if countsEpisodes {
            guard total.minutes > 0 else { return Text("How long they ran isn't known") }
            return Text("About \(Duration.seconds(total.minutes * DataLimits.secondsPerMinute), format: Self.averageDay)")
        }
        switch scope {
        case let .year(year):
            if total.episodes == 0 { return Text("Nothing logged in \(String(year)) yet") }
            guard let minutes = breakdown.minutesADay(in: scope) else { return episodes }
            return Text("\(episodes) · about \(Duration.seconds(minutes * DataLimits.secondsPerMinute), format: Self.averageDay) a day")
        case .allTime:
            return breakdown.firstYear.map { Text("\(episodes) since \(String($0))") } ?? episodes
        case .dateUnknown:
            return Text("\(episodes) marked watched without a date")
        }
    }

    private static let averageDay = Duration.UnitsFormatStyle(allowedUnits: [.hours, .minutes], width: .abbreviated)

    private var spoken: Text {
        let headline = countsEpisodes
            ? Text("^[\(total.episodes) episode](inflect: true)") : Text("^[\(total.hours) hour](inflect: true)")
        return Text("\(Text(name(of: scope))): \(headline), \(footnote)")
    }

    /// A year's twelve months, or every year side by side, each year opening its months; a line under them says what's picked.
    @ViewBuilder private var chart: some View {
        let months = monthBars
        if !months.isEmpty {
            ProfileBars(bars: months, picked: pickedMonth, hint: Text("Shows this month's hours.")) { id in
                pickedMonth = pickedMonth == id ? nil : id
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Watch Time by Month"))
            monthNote
        } else if breakdown.bars.count > 1 {
            let shown = scope == .allTime ? nil : AccessibilityID.Profile.watchTimeBar(identifier(of: scope))
            ProfileBars(bars: yearBars, picked: shown, hint: Text("Shows this period's watch time.")) { id in
                let bar = breakdown.bars.first { AccessibilityID.Profile.watchTimeBar(identifier(of: $0.scope)) == id }
                picked = bar?.scope == scope ? .allTime : bar?.scope
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Watch Time by Year"))
            Text("Tap a year to see its months.")
                .textRole(.meta)
        }
    }

    private var minutesByMonth: [Int] {
        guard case let .year(year) = scope else { return [] }
        return breakdown.minutesByMonth(in: year)
    }

    private var monthBars: [ProfileBar] {
        guard let most = minutesByMonth.max(), most > 0 else { return [] }
        return minutesByMonth.enumerated().map { index, minutes in
            ProfileBar(
                id: AccessibilityID.Profile.watchTimeMonth(index + 1),
                label: Self.calendar.veryShortStandaloneMonthSymbols[index],
                value: minutes,
                spokenName: Text(Self.calendar.standaloneMonthSymbols[index]),
                spokenValue: Text("^[\(hours(of: minutes)) hour](inflect: true)")
            )
        }
    }

    /// The picked month and its hours, or the busiest one until a bar is tapped.
    @ViewBuilder private var monthNote: some View {
        let minutes = minutesByMonth
        let picked = minutes.indices.first { AccessibilityID.Profile.watchTimeMonth($0 + 1) == pickedMonth }
        if let index = picked ?? minutes.indices.max(by: { minutes[$0] < minutes[$1] }) {
            let name = Self.calendar.standaloneMonthSymbols[index]
            let time = Text("^[\(hours(of: minutes[index])) hour](inflect: true)")
            Group {
                if picked == nil { Text("Busiest in \(name) · \(time)") } else { Text("\(name) · \(time)") }
            }
            .textRole(.meta)
            .contentTransition(.numericText())
            .motionSensitiveAnimation(.snappy, value: pickedMonth)
        }
    }

    private var yearBars: [ProfileBar] {
        breakdown.bars.map { bar in
            ProfileBar(
                id: AccessibilityID.Profile.watchTimeBar(identifier(of: bar.scope)),
                label: bar.scope == .dateUnknown ? String(localized: "Unknown") : identifier(of: bar.scope),
                value: bar.minutes,
                spokenName: Text(name(of: bar.scope)),
                spokenValue: Text("^[\(bar.hours) hour](inflect: true)")
            )
        }
    }

    private static let calendar = Calendar.localGregorian

    private func hours(of minutes: Int) -> Int {
        WatchTimeTotal(scope: scope, episodes: 0, minutes: minutes).hours
    }

    /// The picked year's review, all year round, unless the card above is already offering that very year.
    @ViewBuilder private var reviewRow: some View {
        if case let .year(year) = scope, total.episodes > 0, let review, year != review.featured {
            YearInReviewRow(year: year, isSoFar: year == breakdown.currentYear, link: review)
                .transition(.opacity)
        }
    }

    private func name(of scope: WatchTimeScope) -> LocalizedStringKey {
        switch scope {
        case .allTime: "All Time"
        case let .year(year): "\(String(year))"
        case .dateUnknown: "Date Unknown"
        }
    }

    /// A bar's name: the year, or date-unknown.
    private func identifier(of scope: WatchTimeScope) -> String {
        if case let .year(year) = scope { String(year) } else { AccessibilityID.Profile.dateUnknownBar }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    NavigationStack {
        ScrollView {
            WatchTimeCard(breakdown: model.watchTime(), owner: PreviewSamples.owner)
                .padding()
        }
        .background(Palette.groupedBackground)
    }
    .task { await model.load() }
}
