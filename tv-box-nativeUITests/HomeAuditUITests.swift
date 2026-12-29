import XCTest

final class HomeAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testAnEmptyHomeAndNotificationsPassTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        // The posters' names keep room for each other in a row, so they shrink a little before they wrap.
        try audit(app, skipping: .dynamicType)
        openNotifications(app)
        try audit(app, skipping: .textClipped)
    }

    @MainActor
    func testAnEmptyHomeAndNotificationsPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.app(
            scenario: UILaunch.Scenario.ready,
            extraArguments: UILaunch.darkLargestArguments
        )
        app.waitForHome()
        try audit(app)
        openNotifications(app)
        try audit(app)
    }

    @MainActor
    private func openNotifications(_ app: XCUIApplication) {
        app.buttons[AccessibilityID.Notifications.bell].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Notifications"].appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testNowWatchingAndYourListsPassTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.waitForHomeTile(ShowID.bear)
        try audit(app)

        let lists = app.anyElement(AccessibilityID.Home.lists)
        app.scroll(toExisting: lists)
        app.scroll(to: lists.buttons.firstMatch)
        try audit(app)
    }

    @MainActor
    func testNowWatchingPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: UILaunch.darkLargestArguments)
        app.waitForHome()
        app.waitForHomeTile(ShowID.bear)
        try audit(app)
    }

    @MainActor
    func testComingUpAndTheWatchlistPassTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: UILaunch.darkModeArguments)
        app.waitForHome()
        app.scroll(to: app.buttons[AccessibilityID.Home.addToCalendar(ShowID.severance)])
        try audit(app)
        let watchlist = app.anyElement(AccessibilityID.Home.watchlist)
        app.scroll(toExisting: watchlist)
        app.scroll(to: watchlist.buttons.firstMatch)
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
            XCTAssertTrue(app.anyElement(AccessibilityID.Watchlist.screen).appears(timeout: UITimeout.navigation))
            try audit(app)
            app.terminate()
        }
    }
}
