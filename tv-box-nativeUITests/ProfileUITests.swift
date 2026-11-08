import XCTest

final class ProfileUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openProfile() -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openTab("Profile")
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.followers].waitForExistence(timeout: UITimeout.element))
        return app
    }

    @MainActor
    private func row(_ app: XCUIApplication, startingWith text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", text)).firstMatch
    }

    @MainActor
    private func showSection(_ app: XCUIApplication, _ title: String) {
        app.scroll(to: app.buttons[title])
        app.buttons[title].tap()
    }

    @MainActor
    func testTheHeaderCountsFollowersAndTheStatsCountRatings() {
        let app = openProfile()

        XCTAssertTrue(app.buttons[AccessibilityID.Profile.followers].label.contains("1 Follower"))
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.following].label.contains("1 Following"))
        XCTAssertTrue(app.staticTexts["Shows Rated"].exists)
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Profile.ratings].waitForExistence(timeout: UITimeout.element))
    }

    @MainActor
    func testTheDiarySaysWhatWasWatchedInFullWords() {
        let app = openProfile()

        let bear = row(app, startingWith: "The Bear, Watched Season 1, Episodes 1 to 3")
        app.scroll(to: bear)
        bear.tap()

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].waitForExistence(timeout: UITimeout.element))
    }

    @MainActor
    func testHistoryFiltersCanNarrowToNothingAndBeCleared() {
        let app = openProfile()
        showSection(app, "History")
        app.scroll(to: row(app, startingWith: "Andor"))

        app.buttons[AccessibilityID.Profile.historyFilter].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Rated,")).firstMatch.tapWhenReady()
        app.buttons["Not Rated"].tapWhenReady()
        app.buttons["Done"].tap()

        let clear = app.buttons["Clear Filters"]
        app.scroll(to: clear)
        clear.tap()
        app.scroll(to: row(app, startingWith: "Andor"))
    }

    @MainActor
    func testRemovingAShowFromTheWatchlistCanBeUndone() {
        let app = openProfile()
        showSection(app, "Watchlist")
        let slowHorses = row(app, startingWith: "Slow Horses")
        app.scroll(to: slowHorses)

        slowHorses.swipeLeft()
        app.buttons["Remove"].tapWhenReady()
        XCTAssertTrue(slowHorses.waitForNonExistence(timeout: UITimeout.element))

        app.buttons[AccessibilityID.Undo.button].tapWhenReady()
        XCTAssertTrue(slowHorses.waitForExistence(timeout: UITimeout.element))
    }

    @MainActor
    func testANewListIsNamedInAnAlert() {
        let app = openProfile()
        showSection(app, "Lists")

        app.buttons[AccessibilityID.Profile.newList].tapWhenReady()
        let alert = app.alerts["New List"]
        alert.textFields.firstMatch.tapAndType("Comfort Shows")
        alert.buttons["Create"].tap()

        XCTAssertTrue(app.staticTexts["Comfort Shows"].waitForExistence(timeout: UITimeout.element))
    }

    @MainActor
    func testFollowersOpenInASheet() {
        let app = openProfile()

        app.buttons[AccessibilityID.Profile.followers].tap()

        XCTAssertTrue(app.staticTexts["Ada Lovelace"].waitForExistence(timeout: UITimeout.element))
    }

    @MainActor
    func testFollowingAMemberCountsOnTheProfile() {
        let app = openProfile()
        app.buttons[AccessibilityID.Profile.members].tap()

        let linus = app.buttons[AccessibilityID.Members.follow("linus")]
        linus.tapWhenReady()
        XCTAssertTrue(linus.waitForLabel(containing: "Following"))

        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.following].waitForLabel(containing: "2 Following"))
    }

    @MainActor
    func testMembersAreSearchable() {
        let app = openProfile()
        app.buttons[AccessibilityID.Profile.members].tap()
        XCTAssertTrue(app.staticTexts["Grace Hopper"].waitForExistence(timeout: UITimeout.element))

        let search = app.searchFields.firstMatch
        search.tapAndType("ada")

        XCTAssertTrue(app.staticTexts["Ada Lovelace"].waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(app.staticTexts["Grace Hopper"].waitForNonExistence(timeout: UITimeout.element))
    }
}
