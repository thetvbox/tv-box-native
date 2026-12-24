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
    func testAnActorsNameFindsTheirShowsAndWhoTheyPlayed() {
        let app = search("nora vale shows")

        let header = app.anyElement(AccessibilityID.Search.personHeader)
        XCTAssertTrue(header.appears(timeout: UITimeout.element))
        XCTAssertTrue(header.label.contains("Nora Vale"), header.label)
        XCTAssertTrue(header.label.contains("Actor"), header.label)
        let results = app.otherElements[AccessibilityID.Search.results]
        XCTAssertTrue(results.buttons.matching(NSPredicate(format: "label CONTAINS %@", "as Helly")).firstMatch.exists)
    }

    @MainActor
    func testAFaceAppearsWhileTypingAndLeadsToTheirShows() {
        let app = search("nora")

        app.buttons[AccessibilityID.Search.person(ShowID.noraVale)].tapWhenReady()

        XCTAssertTrue(app.anyElement(AccessibilityID.Search.personHeader).appears(timeout: UITimeout.element))
        XCTAssertEqual(app.searchField().value as? String, "Nora Vale")
        app.buttons["Remove Nora Vale"].tapWhenReady()
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.personHeader).disappears(timeout: UITimeout.element))
    }

    @MainActor
    func testAMisspeltTitleShowsWhatWasMeant() {
        let app = search("severence")
        XCTAssertTrue(app.element(containing: "Showing results for “Severance”").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.otherElements[AccessibilityID.Search.results].buttons.firstMatch.exists)
    }

    @MainActor
    func testDescribingAShowOffersWhatItCouldBe() {
        let app = search("the one with the office and the elevator qq", [UILaunch.intelligenceArgument])
        let guesses = app.anyElement(AccessibilityID.Search.guesses)
        XCTAssertTrue(guesses.appears(timeout: UITimeout.element))
        XCTAssertTrue(guesses.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Severance")).firstMatch.exists)
    }

    @MainActor
    func testTheClosestShowsComeWhenNothingFitsItAll() {
        let app = search("comedy drama from the 1950s")
        XCTAssertTrue(app.element(containing: "Nothing fits all of that").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.otherElements[AccessibilityID.Search.results].buttons.firstMatch.exists)
    }

    @MainActor
    func testAPersonsShowsPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = search("nora vale\n", UILaunch.darkModeArguments + UILaunch.largestTextArguments)
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.personHeader).appears(timeout: UITimeout.element))
        XCTAssertTrue(app.keyboards.firstMatch.disappears(timeout: UITimeout.navigation))
        try audit(app)
    }
}
