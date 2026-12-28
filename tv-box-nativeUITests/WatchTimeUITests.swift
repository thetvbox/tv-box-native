import XCTest

final class WatchTimeUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openProfile(_ extraArguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.watchYears] + extraArguments)
        app.scroll(to: totals(app))
        return app
    }

    @MainActor
    private func totals(_ app: XCUIApplication) -> XCUIElement {
        app.anyElement(AccessibilityID.Profile.watchTimeTotals)
    }

    /// Waits for the totals to name a period, since the numbers roll in as it changes.
    @MainActor
    private func totals(_ app: XCUIApplication, startWith prefix: String) -> Bool {
        UIWait.until(UITimeout.element) { totals(app).exists && totals(app).label.hasPrefix(prefix) }
    }

    @MainActor
    private func choose(_ period: String, in app: XCUIApplication) {
        app.tapMenu(app.buttons[AccessibilityID.Profile.watchTimePeriod])
        // The menu's item, not the chart's bar of the same name, which has an identifier.
        app.buttons.matching(NSPredicate(format: "label == %@ AND identifier == ''", period)).firstMatch.tapWhenReady()
    }

    @MainActor
    func testTheHoursAreComparedWithWhatSuitsTheShowsWithinATap() {
        let app = openProfile([UITestArgument.intelligence])
        choose("All Time", in: app)
        let comparison = app.buttons[AccessibilityID.Profile.watchTimeComparison]
        app.scroll(to: comparison)
        // It leads when it was found in time, and otherwise waits for the first tap.
        if !comparison.label.contains("therapy session") { comparison.tap() }
        XCTAssertTrue(UIWait.until(UITimeout.element) { comparison.label.contains("therapy session") })
    }

    /// The year the card opens on.
    private var thisYear: String {
        String(Calendar.current.component(.year, from: .now))
    }

    @MainActor
    func testWatchTimeGoesFromThisYearToAnyOtherToWhatHasNoDateAndToAYearsReview() {
        let app = openProfile()
        let earlierYear = RecapSeed.rewatchYear
        let review = app.buttons[AccessibilityID.Profile.watchTimeReview]
        XCTAssertTrue(totals(app, startWith: thisYear))

        let month = app.buttons[AccessibilityID.Profile.watchTimeMonth(Calendar.current.component(.month, from: .now))]
        app.scroll(to: month)
        month.tap()
        XCTAssertTrue(month.waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))
        month.tap()
        XCTAssertTrue(month.waits(for: \.isSelected, toBe: false, timeout: UITimeout.element))

        choose("All Time", in: app)
        XCTAssertTrue(totals(app, startWith: "All Time"))
        let comparison = app.buttons[AccessibilityID.Profile.watchTimeComparison]
        app.scroll(to: comparison)
        let first = comparison.label
        comparison.tap()
        XCTAssertTrue(UIWait.until(UITimeout.element) { comparison.label != first })

        choose("Date Unknown", in: app)
        XCTAssertTrue(totals(app, startWith: "Date Unknown: 50 hours, 60 episodes marked watched without a date"))
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.watchTimeTopShow].label.hasSuffix("50 hours"))
        XCTAssertFalse(review.exists)

        choose("All Time", in: app)
        let bar = app.buttons[AccessibilityID.Profile.watchTimeBar(earlierYear)]
        app.scroll(to: bar)
        bar.tap()
        XCTAssertTrue(totals(app, startWith: "\(earlierYear): 2 hours, 2 episodes"))
        app.scroll(to: review)
        review.tap()
        XCTAssertTrue(app.navigationBars.buttons[earlierYear].appears(timeout: UITimeout.navigation))
    }
}
