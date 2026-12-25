import XCTest

final class WatchTimeUITests: XCTestCase {
    private let earlierDaysAgo = 400.0
    private let secondsPerDay = 86_400.0

    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openProfile() -> XCUIApplication {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: ["-uitest-watch-years"])
        app.scroll(to: totals(app))
        return app
    }

    @MainActor
    private func totals(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)[AccessibilityID.Profile.watchTimeTotals]
    }

    /// The year the seeded earlier episodes fall in, which is last year or, early in January, the one before.
    private var earlierYear: String {
        String(Calendar.current.component(.year, from: Date(timeIntervalSinceNow: -earlierDaysAgo * secondsPerDay)))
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

    /// The year the card opens on.
    private var thisYear: String {
        String(Calendar.current.component(.year, from: .now))
    }

    @MainActor
    func testWatchTimeStartsOnThisYearAndABarPicksAnother() {
        let app = openProfile()
        XCTAssertTrue(totals(app, startWith: thisYear))

        choose("All Time", in: app)
        XCTAssertTrue(totals(app, startWith: "All Time"))
        let bar = app.buttons[AccessibilityID.Profile.watchTimeBar(earlierYear)]
        app.scroll(to: bar)
        bar.tap()

        XCTAssertTrue(totals(app, startWith: "\(earlierYear): 2 hours, 2 episodes"))
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.watchTimeReview].appears(timeout: UITimeout.element))
        choose("All Time", in: app)
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.watchTimeReview].disappears(timeout: UITimeout.element))
    }

    @MainActor
    func testTheMenuOffersDateUnknownAndItsMostWatchedShow() {
        let app = openProfile()

        choose("Date Unknown", in: app)
        XCTAssertTrue(totals(app, startWith: "Date Unknown: 50 hours, 60 episodes marked watched without a date"))
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.watchTimeTopShow].label.hasSuffix("50 hours"))
    }

    @MainActor
    func testTheComparisonChangesWithEachTap() {
        let app = openProfile()
        choose("All Time", in: app)
        let comparison = app.buttons[AccessibilityID.Profile.watchTimeComparison]
        app.scroll(to: comparison)
        let first = comparison.label

        comparison.tap()

        XCTAssertTrue(UIWait.until(UITimeout.element) { comparison.label != first })
    }

    @MainActor
    func testAYearsReviewOpensOnThatYear() {
        let app = openProfile()
        choose(earlierYear, in: app)

        let review = app.buttons[AccessibilityID.Profile.watchTimeReview]
        app.scroll(to: review)
        review.tap()

        XCTAssertTrue(app.navigationBars.buttons[earlierYear].appears(timeout: UITimeout.navigation))
    }
}
