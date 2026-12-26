import XCTest

/// Searching by someone's name, with a typo, and by describing a show.
final class SearchPeopleUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func search(_ words: String, _ arguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        app.waitForHome()
        app.openSearch()
        app.searchField().tapAndType(words)
        return app
    }

    @MainActor
    func testAnActorsNameTypedOrPickedByFaceFindsTheirShows() {
        let app = search("nora vale shows")
        let header = app.anyElement(AccessibilityID.Search.personHeader)
        XCTAssertTrue(header.appears(timeout: UITimeout.element))
        XCTAssertTrue(header.label.contains("Nora Vale"), header.label)
        XCTAssertTrue(header.label.contains("Actor"), header.label)
        let results = app.otherElements[AccessibilityID.Search.results]
        XCTAssertTrue(results.button(containing: "as Helly").exists)

        app.searchField().clearAndTypeText("nora")
        app.buttons[AccessibilityID.Search.person(ShowID.noraVale)].tapWhenReady()
        XCTAssertTrue(header.appears(timeout: UITimeout.element))
        XCTAssertEqual(app.searchField().value as? String, "Nora Vale")
        app.buttons["Remove Nora Vale"].tapWhenReady()
        XCTAssertTrue(header.disappears(timeout: UITimeout.element))
    }

    @MainActor
    func testATypoIsForgivenAndTheClosestShowsComeWhenNothingFitsItAll() {
        let app = search("severence")
        let results = app.otherElements[AccessibilityID.Search.results]
        XCTAssertTrue(app.element(containing: "Showing results for “Severance”").appears(timeout: UITimeout.element))
        XCTAssertTrue(results.buttons.firstMatch.exists)

        app.searchField().clearAndTypeText("comedy drama from the 1950s")
        XCTAssertTrue(app.element(containing: "Nothing fits all of that").appears(timeout: UITimeout.element))
        XCTAssertTrue(results.buttons.firstMatch.exists)

        app.searchField().clearAndTypeText("smuggling ferry blizzard")
        XCTAssertTrue(app.element(containing: "so these come closest.").appears(timeout: UITimeout.element))
        XCTAssertTrue(results.button(containing: "Night Ferry").exists)
    }

    @MainActor
    func testDescribingAShowOffersWhatItCouldBe() {
        let app = search("the one with the office and the elevator qq", [UITestArgument.intelligence])
        let guesses = app.anyElement(AccessibilityID.Search.guesses)
        XCTAssertTrue(guesses.appears(timeout: UITimeout.element))
        XCTAssertTrue(guesses.button(containing: "Severance").exists)
    }

    @MainActor
    func testAPersonsShowsPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = search("nora vale\n", UILaunch.darkLargestArguments)
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.personHeader).appears(timeout: UITimeout.element))
        XCTAssertTrue(app.keyboards.firstMatch.disappears(timeout: UITimeout.navigation))
        try audit(app)
    }
}
