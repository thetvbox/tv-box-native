import XCTest

/// Runs Apple's accessibility audit on Home and Notifications.
final class HomeAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// The show the `watching` scenario has a new episode of, whose card has a mark button.
    private static let watchingShow = 136_315

    @MainActor
    func testSignedInHomePassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        try audit(app)
    }

    @MainActor
    func testSignedInHomePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.app(
            scenario: UILaunch.Scenario.ready,
            extraArguments: UILaunch.darkModeArguments + UILaunch.largestTextArguments
        )
        app.waitForHome()
        try audit(app)
    }

    @MainActor
    func testNowWatchingPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        XCTAssertTrue(app.buttons[AccessibilityID.Home.markNext(Self.watchingShow)].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testNowWatchingPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: arguments)
        app.waitForHome()
        XCTAssertTrue(app.buttons[AccessibilityID.Home.markNext(Self.watchingShow)].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testComingUpAndTheWatchlistPassTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: UILaunch.darkModeArguments)
        app.waitForHome()
        let watchlist = app.scrollViews[AccessibilityID.Home.watchlist]
        app.scroll(toExisting: watchlist)
        app.scroll(to: watchlist.buttons.firstMatch)
        try audit(app)
    }

    @MainActor
    func testYourListsPassTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        let lists = app.scrollViews[AccessibilityID.Home.lists]
        app.scroll(toExisting: lists)
        app.scroll(to: lists.buttons.firstMatch)
        try audit(app)
    }

    @MainActor
    func testTheWholeWatchlistPassesTheAuditInLightAndDarkMode() throws {
        for arguments in [[], UILaunch.darkModeArguments] {
            let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: arguments)
            app.waitForHome()
            let seeAll = app.buttons[AccessibilityID.Home.watchlistSeeAll]
            app.scroll(to: seeAll)
            seeAll.tap()
            XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Watchlist.screen].waitForExistence(timeout: UITimeout.navigation))
            try audit(app)
            app.terminate()
        }
    }

    @MainActor
    func testNotificationsPassTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.buttons[AccessibilityID.Notifications.bell].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Notifications"].waitForExistence(timeout: UITimeout.navigation))
        try audit(app, skipping: .textClipped)
    }

    @MainActor
    func testNotificationsPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        app.waitForHome()
        app.buttons[AccessibilityID.Notifications.bell].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Notifications"].waitForExistence(timeout: UITimeout.navigation))
        try audit(app)
    }
}
