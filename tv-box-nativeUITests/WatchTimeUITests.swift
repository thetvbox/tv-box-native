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
        app.buttons[AccessibilityID.Profile.watchTimePeriod].tap()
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

        let bar = app.buttons[AccessibilityID.Profile.watchTimeBar(earlierYear)]
        app.scroll(to: bar)
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.watchTimeBar(thisYear)].isSelected)
        XCTAssertFalse(bar.isSelected)
        bar.tap()

        XCTAssertTrue(totals(app).waits(for: \.label, toBe: "\(earlierYear): 2 episodes, 2 hours", timeout: UITimeout.element))
        XCTAssertTrue(bar.waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))
        let review = app.buttons[AccessibilityID.Profile.watchTimeReview]
        XCTAssertTrue(review.appears(timeout: UITimeout.element))
        bar.tap()
        XCTAssertTrue(totals(app, startWith: "All Time"))
        XCTAssertTrue(totals(app).label.hasSuffix("2 days"))
        XCTAssertTrue(review.disappears(timeout: UITimeout.element))
    }

    @MainActor
    func testTheMenuOffersDateUnknownAndBackToAllTime() {
        let app = openProfile()

        choose("Date Unknown", in: app)
        XCTAssertTrue(totals(app).waits(for: \.label, toBe: "Date Unknown: 60 episodes, 50 hours, 2 days", timeout: UITimeout.element))
        XCTAssertTrue(app.staticTexts["Episodes marked watched without a date."].exists)

        choose("All Time", in: app)
        XCTAssertTrue(totals(app, startWith: "All Time"))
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
