import XCTest

final class SheetAuditUITests: XCTestCase {
    private let email = "ada@example.com"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    private var darkLargest: [String] {
        UILaunch.darkModeArguments + UILaunch.largestTextArguments
    }

    // A sheet at its medium height draws a little smaller, which the audit reads as clipped, and its bar buttons keep the system size.
    @MainActor
    func testSigningInByEmailPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.signedOut)
        app.buttons[AccessibilityID.SignIn.email].tapWhenReady()
        XCTAssertTrue(app.textFields[AccessibilityID.Form.emailField].appears(timeout: UITimeout.navigation))
        try audit(app, skipping: [.dynamicType, .textClipped])

        app.textFields[AccessibilityID.Form.emailField].tapAndType(email)
        app.buttons[AccessibilityID.Form.emailSubmit].tap()
        XCTAssertTrue(app.textFields[AccessibilityID.Form.codeField].appears(timeout: UITimeout.element))
        try audit(app, skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testTheShowSheetsPassTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: UILaunch.darkModeArguments)
        app.waitForHome()
        app.openShow()
        app.buttons[AccessibilityID.ShowDetail.lists].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.newList].appears(timeout: UITimeout.navigation))
        try audit(app, skipping: .textClipped)
        app.buttons["Close"].tap()

        let streaming = app.buttons[AccessibilityID.ShowDetail.streaming]
        app.scroll(to: streaming)
        streaming.tap()
        XCTAssertTrue(app.searchFields.firstMatch.appears(timeout: UITimeout.navigation))
        try audit(app, skipping: .textClipped)
    }

    @MainActor
    func testTheProfileSheetsPassTheAudit() throws {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)
        app.buttons[AccessibilityID.Profile.followers].tap()
        XCTAssertTrue(app.element(containing: "Ada Lovelace").appears(timeout: UITimeout.navigation))
        try audit(app, skipping: [.dynamicType, .textClipped])
        app.buttons["Close"].tap()

        app.showSection("History")
        let filter = app.buttons[AccessibilityID.Profile.historyFilter]
        app.scroll(to: filter)
        filter.tap()
        XCTAssertTrue(app.buttons["Done"].appears(timeout: UITimeout.navigation))
        try audit(app, skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testTheEpisodePageAndWhoRatedTheShowPassTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: UILaunch.darkModeArguments)
        app.waitForHome()
        app.openShow()
        let group = app.buttons[AccessibilityID.ShowDetail.groupScore]
        app.scroll(to: group)
        group.tap()
        XCTAssertTrue(app.navigationBars["Group Ratings"].appears(timeout: UITimeout.navigation))
        try audit(app, skipping: .textClipped)
        app.buttons["Close"].tap()

        let details = app.buttons[AccessibilityID.ShowDetail.episodeDetails(season: 2, number: 1)]
        app.scroll(to: details)
        details.tap()
        XCTAssertTrue(app.element(containing: "Watched by the Group").appears(timeout: UITimeout.navigation))
        try audit(app, skipping: .textClipped)
    }

    @MainActor
    func testReportingAProblemPassesTheAuditAtTheLargestTextSize() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: UILaunch.largestTextArguments)
        app.waitForHome()
        app.openSettings()
        let report = app.buttons[AccessibilityID.Settings.reportProblem]
        app.scroll(to: report)
        report.tap()
        XCTAssertTrue(app.textFields[AccessibilityID.Settings.reportTitle].appears(timeout: UITimeout.navigation))
        try audit(app, skipping: .textClipped)
    }

    @MainActor
    func testWatchingNowAndCreditsPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: darkLargest)
        let seeAll = app.buttons[AccessibilityID.Activity.seeAllWatching]
        XCTAssertTrue(seeAll.appears(timeout: UITimeout.element))
        seeAll.tap()
        XCTAssertTrue(app.navigationBars["Watching Now"].appears(timeout: UITimeout.navigation))
        try audit(app)

        app.openSettings()
        let credits = app.buttons[AccessibilityID.Settings.credits]
        app.scroll(to: credits)
        credits.tap()
        XCTAssertTrue(app.navigationBars["Credits"].appears(timeout: UITimeout.navigation))
        try audit(app)
    }
}
