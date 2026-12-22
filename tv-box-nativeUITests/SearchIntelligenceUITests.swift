import XCTest

/// Picks for You, tuning them, and searching in plain words, with a stand-in for Apple Intelligence that answers the same way every time.
final class SearchIntelligenceUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openSearch(_ scenario: String, _ arguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(scenario: scenario, extraArguments: arguments)
        app.waitForHome()
        app.openSearch()
        return app
    }

    @MainActor
    private func picks(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)[AccessibilityID.Search.picks].firstMatch
    }

    @MainActor
    private func pick(_ name: String, in app: XCUIApplication) -> XCUIElement {
        picks(app).buttons.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
    }

    @MainActor
    func testPicksForYouSayWhyEachShowWasPickedAndTakeNoForAnAnswer() {
        let app = openSearch(UILaunch.Scenario.watching)
        let charted = pick("Night Ferry", in: app)
        XCTAssertTrue(charted.appears(timeout: UITimeout.element))
        XCTAssertTrue(charted.label.contains("#3 on Apple TV"), charted.label)
        XCTAssertTrue(charted.label.contains("Because you watched"), charted.label)

        charted.press(forDuration: UITimeout.longPress)
        app.buttons["Not Interested"].tapWhenReady()
        XCTAssertTrue(charted.disappears(timeout: UITimeout.element))
        app.tapUndo()
        XCTAssertTrue(charted.appears(timeout: UITimeout.element))

        charted.press(forDuration: UITimeout.longPress)
        app.buttons["More Like This"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Suggesting More Like Night Ferry").appears(timeout: UITimeout.element))
        XCTAssertTrue(charted.disappears(timeout: UITimeout.element), "a show asked about has been seen")
        app.tapUndo()
        XCTAssertTrue(charted.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testTuningChangesThePicksBehindTheSheet() {
        let app = openSearch(UILaunch.Scenario.watching)
        XCTAssertTrue(picks(app).buttons.firstMatch.appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Search.tunePicks].tapWhenReady()

        let horror = app.buttons["Horror"].firstMatch
        horror.tapWhenReady()
        XCTAssertTrue(horror.waitForValue("More"))
        XCTAssertTrue(app.element(containing: "You asked for more Horror").appears(timeout: UITimeout.element))
        horror.tap()
        XCTAssertTrue(horror.waitForValue("Less"))

        app.buttons[AccessibilityID.Search.resetPicks].tapWhenReady()
        XCTAssertTrue(horror.waitForValue("As usual"))
        app.navigationBars["Tune Picks"].buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["Tune Picks"].disappears(timeout: UITimeout.element))
    }

    @MainActor
    func testWhatPicksAreBasedOnCanBeLookedAtAndChanged() {
        let app = openSearch(UILaunch.Scenario.watching)
        let less = pick("Night Ferry", in: app)
        XCTAssertTrue(less.appears(timeout: UITimeout.element))
        less.press(forDuration: UITimeout.longPress)
        app.buttons["Less Like This"].tapWhenReady()
        app.buttons[AccessibilityID.Search.tunePicks].tapWhenReady()
        let sheet = app.navigationBars["Tune Picks"]
        XCTAssertTrue(sheet.appears(timeout: UITimeout.element))
        sheet.swipeUp()

        app.segmentedControls.buttons["Any Age"].tapWhenReady()
        app.collectionViews.buttons["Hulu"].firstMatch.tapWhenReady()
        let basedOn = app.buttons[AccessibilityID.Search.picksBasedOn].firstMatch
        app.scroll(to: basedOn)
        basedOn.tap()

        XCTAssertTrue(app.navigationBars["Based On"].appears(timeout: UITimeout.navigation))
        app.buttons["Remove Night Ferry"].tapWhenReady()
        XCTAssertTrue(app.buttons["Remove Night Ferry"].disappears(timeout: UITimeout.element))
        app.switches.matching(NSPredicate(format: "label CONTAINS %@", "Severance")).firstMatch.flipWhenReady()
    }

    @MainActor
    func testHorrorMoviesFindsHorrorShowsWithoutAppleIntelligence() {
        let app = openSearch(UILaunch.Scenario.ready)

        app.searchFields.firstMatch.tapAndType("horror movies")
        let results = app.otherElements[AccessibilityID.Search.results]
        XCTAssertTrue(results.appears(timeout: UITimeout.element))
        XCTAssertTrue(results.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Night Ferry")).firstMatch.exists)
        XCTAssertFalse(results.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Severance")).firstMatch.exists)
        XCTAssertTrue(app.element(containing: "these are shows rather than movies").exists)

        app.searchFields.firstMatch.clearAndTypeText("comedy drama")
        let comedy = app.buttons["Remove Comedy"]
        XCTAssertTrue(comedy.appears(timeout: UITimeout.element))
        comedy.tap()
        XCTAssertTrue(comedy.disappears(timeout: UITimeout.element))
        let severance = results.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Severance")).firstMatch
        XCTAssertTrue(severance.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testASuggestedSearchFillsTheFieldAndATitleOfThatNameLeads() {
        let app = openSearch(UILaunch.Scenario.ready)
        app.searchFields.firstMatch.tap()

        app.buttons[AccessibilityID.Search.example(0)].tapWhenReady()
        XCTAssertTrue(app.buttons["Remove Horror"].appears(timeout: UITimeout.element))
        XCTAssertEqual(app.searchFields.firstMatch.value as? String, "New horror shows")
        let titles = app.descendants(matching: .any)[AccessibilityID.Search.titles].firstMatch
        XCTAssertFalse(titles.exists)

        app.searchFields.firstMatch.clearAndTypeText("horror")
        XCTAssertTrue(titles.appears(timeout: UITimeout.element))
        XCTAssertTrue(titles.buttons.matching(NSPredicate(format: "label CONTAINS %@", "A Quiet Horror")).firstMatch.exists)
        XCTAssertFalse(titles.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Night Ferry")).firstMatch.exists)
    }

    @MainActor
    func testAppleIntelligenceWorksOutWhatTheAppCantByItself() {
        let app = openSearch(UILaunch.Scenario.ready, [UILaunch.intelligenceArgument])

        let search = app.searchFields.firstMatch
        search.tapAndType("something to cry over")
        XCTAssertTrue(app.element(containing: "Working out what you mean").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons["Remove Drama"].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Read with Apple Intelligence").exists)

        search.clearAndTypeText("zzz zzz zzz")
        XCTAssertTrue(app.element(containing: "No Results").appears(timeout: UITimeout.element))

        search.clearAndTypeText("shows that are everything at once")
        XCTAssertTrue(app.element(containing: "Nothing fits all of that").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testWithoutAppleIntelligenceAPartlyUnderstoodSearchSaysWhatItLeftOut() {
        let app = openSearch(UILaunch.Scenario.ready)
        app.searchFields.firstMatch.tapAndType("dramas to cry over")

        XCTAssertTrue(app.buttons["Remove Drama"].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Left out").exists)
    }
}
