import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// How long the member has watched, lit like a TV in a dark room: the hours, the months behind them, what else takes that long.
struct WatchTimeCard: View {
    let breakdown: WatchTimeBreakdown
    let owner: ProfileOwner
    /// Opens Year in Review on a year; nil on someone else's profile.
    var openYearInReview: ((Int) -> Void)?
    /// The period picked, or nil until one is, which reads as this year.
    @State private var picked: WatchTimeScope?
    /// The hours on screen, which roll up from none as the card first appears.
    @State private var shownHours = 0
    /// How many times the light behind the card has moved: once on arrival, and again with each period or comparison.
    @State private var glow = 0
    @ScaledMetric(relativeTo: .largeTitle) private var heroSize = ProfileViewConstants.WatchTime.heroSize

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
            VStack(alignment: .leading, spacing: 0) {
                header
                figures
            }
            skyline
            VStack(spacing: Metrics.spacingXSmall) {
                WatchTimeComparisonRow(minutes: total.minutes) { glow += 1 }
                    .id(scope)
                if let top = breakdown.mostWatched(in: scope) {
                    MostWatchedRow(top: top, owner: owner)
                }
            }
            reviewLink
        }
        .padding(Metrics.spacingMedium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(.white)
        .background { FlowingMesh(colors: MeshPalette.night, step: glow) }
        .clipShape(.rect(cornerRadius: ProfileViewConstants.WatchTime.cornerRadius, style: .continuous))
        .sensoryFeedback(.selection, trigger: scope)
        .motionSensitiveAnimation(.snappy, value: scope)
        .motionSensitiveAnimation(.smooth(duration: ProfileViewConstants.WatchTime.rollSeconds), value: shownHours)
        .onChange(of: total, initial: true) { _, total in
            shownHours = total.hours
            glow += 1
        }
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

    /// The title and the period menu side by side, wrapping once larger text needs the room.
    private var header: some View {
        AdaptiveStack(
            regular: HStackLayout(), accessible: VStackLayout(alignment: .leading, spacing: Metrics.spacingTiny)
        ) {
            Text("Watch Time")
                .font(TextRole.sectionTitle.font)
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
        .tint(.white)
        .fixedSize()
        .accessibilityIdentifier(AccessibilityID.Profile.watchTimePeriod)
    }

    /// The hours as large as the card allows, over the episodes and the average day.
    private var figures: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: Metrics.spacingXSmall) {
                Text(shownHours, format: .number)
                    .font(.system(size: heroSize, weight: .heavy, design: .rounded).monospacedDigit())
                    .contentTransition(.numericText(value: Double(shownHours)))
                    .shadow(
                        color: .white.opacity(ProfileViewConstants.WatchTime.heroGlowOpacity),
                        radius: ProfileViewConstants.WatchTime.heroGlowRadius
                    )
                Text(total.hours == 1 ? "hour" : "hours")
                    .font(.system(.title2, design: .rounded, weight: .bold))
            }
            .lineLimit(1)
            .minimumScaleFactor(ProfileViewConstants.WatchTime.heroSmallestScale)
            footnote
                .font(.subheadline.weight(.medium))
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
        let hours = Text("^[\(total.hours) hour](inflect: true)")
        return Text("\(Text(name(of: scope))): \(hours), \(footnote)")
    }

    /// A year's twelve months, or every year side by side, each one a bar to tap for its own.
    @ViewBuilder private var skyline: some View {
        let months = monthBars
        if !months.isEmpty {
            WatchSkyline(bars: months)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(busiestMonth)
                .transition(.blurReplace)
        } else if breakdown.bars.count > 1 {
            WatchSkyline(bars: yearBars) { scope in picked = scope }
                .accessibilityElement(children: .contain)
                .accessibilityLabel(Text("Watch Time by Year"))
                .transition(.blurReplace)
        }
    }

    private var monthBars: [SkylineBar] {
        guard case let .year(year) = scope else { return [] }
        let minutes = breakdown.minutesByMonth(in: year)
        guard let most = minutes.max(), most > 0 else { return [] }
        let peak = minutes.firstIndex(of: most)
        return minutes.enumerated().map { index, minutes in
            SkylineBar(id: String(index), label: Self.monthInitials[index], minutes: minutes, isLit: index == peak)
        }
    }

    private var yearBars: [SkylineBar] {
        breakdown.bars.map { bar in
            SkylineBar(
                id: identifier(of: bar.scope),
                label: bar.scope == .dateUnknown ? String(localized: "Unknown") : identifier(of: bar.scope),
                minutes: bar.minutes,
                isLit: scope == .allTime || scope == bar.scope,
                scope: bar.scope
            )
        }
    }

    private static let monthInitials = Calendar.localGregorian.veryShortStandaloneMonthSymbols

    private var busiestMonth: Text {
        guard case let .year(year) = scope, let most = breakdown.minutesByMonth(in: year).enumerated().max(by: { $0.element < $1.element })
        else { return Text(verbatim: "") }
        let hours = WatchTimeTotal(scope: scope, episodes: 0, minutes: most.element).hours
        return Text("Busiest in \(Calendar.localGregorian.standaloneMonthSymbols[most.offset]), ^[\(hours) hour](inflect: true)")
    }

    /// Offers an earlier year's Year in Review on your own profile; this year's already has its own card above.
    @ViewBuilder private var reviewLink: some View {
        if case let .year(year) = scope, year != breakdown.currentYear, total.episodes > 0, let openYearInReview {
            Button {
                openYearInReview(year)
            } label: {
                Label("See \(String(year)) in Review", systemImage: ProfileViewConstants.Symbol.yearInReview)
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: Metrics.minimumTapTarget)
                    .foregroundStyle(Palette.night)
                    .background(.white, in: .capsule)
            }
            .buttonStyle(.pressable)
            .accessibilityIdentifier(AccessibilityID.Profile.watchTimeReview)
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
            WatchTimeCard(breakdown: model.watchTime(), owner: PreviewSamples.owner) { _ in }
                .padding()
        }
        .background(Palette.groupedBackground)
    }
    .task { await model.load() }
}
