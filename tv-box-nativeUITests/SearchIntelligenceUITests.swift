import XCTest

/// Picks for You and Ask Search, with a stand-in for Apple Intelligence that answers the same way every time.
final class SearchIntelligenceUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testPicksForYouSayWhyEachShowWasPicked() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.intelligenceArgument])
        app.waitForHome()
        app.openSearch()

        let picks = app.descendants(matching: .any)[AccessibilityID.Search.picks].firstMatch
        XCTAssertTrue(picks.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.staticTexts["Picks for You"].exists)
        XCTAssertTrue(app.element(containing: "Picked because you loved").appears(timeout: UITimeout.element))

        let pick = picks.buttons.firstMatch
        pick.press(forDuration: UITimeout.longPress)
        app.buttons["Not Interested"].tapWhenReady()
        XCTAssertTrue(picks.disappears(timeout: UITimeout.element))
        app.tapUndo()
        XCTAssertTrue(picks.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAnExampleOnTheFrontPageAsksAppleIntelligence() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: [UILaunch.intelligenceArgument])
        app.waitForHome()
        app.openSearch()

        let example = app.buttons[AccessibilityID.Search.askExample(0)]
        XCTAssertTrue(example.appears(timeout: UITimeout.element))
        XCTAssertEqual(example.label, "Short British mysteries")
        example.tap()
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Search.askAnswer].firstMatch.appears(timeout: UITimeout.element))
        XCTAssertEqual(app.searchFields.firstMatch.value as? String, "Short British mysteries")
    }

    @MainActor
    func testAskSearchTurnsPlainWordsIntoFiltersAndSaysWhenItCant() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: [UILaunch.intelligenceArgument])
        app.waitForHome()
        app.openSearch()

        let search = app.searchFields.firstMatch
        search.tapAndType("finished dramas to binge")
        let ask = app.buttons[AccessibilityID.Search.ask]
        XCTAssertTrue(ask.appears(timeout: UITimeout.element))
        XCTAssertFalse(app.element(containing: "No Results").exists)
        ask.tap()
        XCTAssertTrue(app.element(containing: "Understanding your request").appears(timeout: UITimeout.element))
        let answer = app.descendants(matching: .any)[AccessibilityID.Search.askAnswer].firstMatch
        XCTAssertTrue(answer.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Ended").exists)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Slow Horses")).firstMatch.exists)

        search.clearAndTypeText("zzz zzz zzz")
        XCTAssertTrue(answer.disappears(timeout: UITimeout.element))
        ask.tapWhenReady()
        let unclear = app.descendants(matching: .any)[AccessibilityID.Search.askUnclear].firstMatch
        XCTAssertTrue(unclear.appears(timeout: UITimeout.element))

        search.clearAndTypeText("shows that are everything at once")
        ask.tapWhenReady()
        XCTAssertTrue(app.element(containing: "No shows match all of that").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testWithoutAppleIntelligenceSearchOffersNoAskButStillPicks() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openSearch()

        XCTAssertTrue(app.element(containing: "Because you loved").appears(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.Search.askExample(0)].exists)
        app.searchFields.firstMatch.tapAndType("finished dramas to binge")
        XCTAssertTrue(app.element(containing: "No Results").appears(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.Search.ask].exists)
    }
}
