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
        app.anyElement(AccessibilityID.Search.picks)
    }

    @MainActor
    private func pick(_ name: String, in app: XCUIApplication) -> XCUIElement {
        picks(app).button(containing: name)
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
    func testTuningAGenreMovesThePicksAtTheTopOfTheSheet() {
        let app = openSearch(UILaunch.Scenario.watching)
        XCTAssertTrue(picks(app).buttons.firstMatch.appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Search.tunePicks].tapWhenReady()
        let preview = app.anyElement(AccessibilityID.Choice.preview)
        XCTAssertTrue(preview.appears(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.Search.resetPicks].exists, "nothing to reset yet")

        app.scroll(to: app.buttons[AccessibilityID.Search.allGenres])
        app.buttons[AccessibilityID.Search.allGenres].tap()
        let more = app.buttons["More Horror"], less = app.buttons["Less Horror"]
        app.scroll(to: more)
        more.tap()
        XCTAssertTrue(more.waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Popular now in Horror").appears(timeout: UITimeout.element))
        less.tap()
        XCTAssertTrue(less.waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))
        XCTAssertFalse(more.isSelected)

        // Nothing new streams on it, so there's nothing left to pick.
        let service = app.buttons[AccessibilityID.Choice.service("BritBox")]
        app.scroll(to: service)
        service.tap()
        XCTAssertTrue(app.element(containing: "Nothing fits that right now").appears(timeout: UITimeout.element))
        app.navigationBars["Tune Picks"].buttons["Done"].tap()
        XCTAssertTrue(app.element(containing: "Tune it to let more in").appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Search.tunePicks].tapWhenReady()

        app.buttons[AccessibilityID.Search.resetPicks].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Nothing fits that right now").disappears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.Search.resetPicks].disappears(timeout: UITimeout.element))
        app.buttons["Done"].tapWhenReady()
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
        XCTAssertTrue(app.navigationBars["Tune Picks"].appears(timeout: UITimeout.element))

        let anyAge = app.segmentedControls.buttons["Any Age"]
        app.scroll(to: anyAge)
        anyAge.tap()
        let hulu = app.buttons[AccessibilityID.Choice.service("Hulu")]
        app.scroll(to: hulu)
        hulu.tap()
        XCTAssertTrue(app.element(containing: "Only shows on Hulu").appears(timeout: UITimeout.element))
        let basedOn = app.buttons[AccessibilityID.Search.picksBasedOn].firstMatch
        app.scroll(to: basedOn)
        basedOn.tap()

        XCTAssertTrue(app.navigationBars["Based On"].appears(timeout: UITimeout.navigation))
        app.buttons["Remove Night Ferry"].tapWhenReady()
        XCTAssertTrue(app.buttons["Remove Night Ferry"].disappears(timeout: UITimeout.element))
        app.switches.matching(NSPredicate(format: "label CONTAINS %@", "Severance")).firstMatch.flipWhenReady()
    }

    @MainActor
    func testPlainWordsAreUnderstoodWithoutAppleIntelligence() {
        let app = openSearch(UILaunch.Scenario.ready)

        app.searchFields.firstMatch.tapAndType("horror movies")
        let results = app.otherElements[AccessibilityID.Search.results]
        XCTAssertTrue(results.appears(timeout: UITimeout.element))
        XCTAssertTrue(results.button(containing: "Night Ferry").exists)
        XCTAssertFalse(results.button(containing: "Severance").exists)
        XCTAssertTrue(app.element(containing: "these are shows rather than movies").exists)

        app.searchFields.firstMatch.clearAndTypeText("comedy drama")
        let comedy = app.buttons["Remove Comedy"]
        XCTAssertTrue(comedy.appears(timeout: UITimeout.element))
        comedy.tap()
        XCTAssertTrue(comedy.disappears(timeout: UITimeout.element))
        let severance = results.button(containing: "Severance")
        XCTAssertTrue(severance.appears(timeout: UITimeout.element))

        app.searchFields.firstMatch.clearAndTypeText("dramas to unwind with")
        XCTAssertTrue(app.buttons["Remove Drama"].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Left out").exists)
    }

    @MainActor
    func testASuggestedSearchFillsTheFieldAndATitleOfThatNameLeads() {
        let app = openSearch(UILaunch.Scenario.ready)
        app.searchFields.firstMatch.tap()

        app.buttons[AccessibilityID.Search.example(0)].tapWhenReady()
        XCTAssertTrue(app.buttons["Remove Horror"].appears(timeout: UITimeout.element))
        XCTAssertEqual(app.searchFields.firstMatch.value as? String, "New horror shows")
        let titles = app.anyElement(AccessibilityID.Search.titles)
        XCTAssertFalse(titles.exists)

        app.searchFields.firstMatch.clearAndTypeText("horror")
        XCTAssertTrue(titles.appears(timeout: UITimeout.element))
        XCTAssertTrue(titles.button(containing: "A Quiet Horror").exists)
        XCTAssertFalse(titles.button(containing: "Night Ferry").exists)
    }

    @MainActor
    func testAppleIntelligenceWorksOutWhatTheAppCantByItself() {
        let app = openSearch(UILaunch.Scenario.ready, [UITestArgument.intelligence])

        let search = app.searchFields.firstMatch
        search.tapAndType("something to unwind with")
        XCTAssertTrue(app.element(containing: "Working out what you mean").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons["Remove Drama"].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Read with Apple Intelligence").exists)

        search.clearAndTypeText("zzz zzz zzz")
        XCTAssertTrue(app.element(containing: "No Results").appears(timeout: UITimeout.element))

        search.clearAndTypeText("shows that are everything at once")
        XCTAssertTrue(app.element(containing: "Nothing fits all of that").appears(timeout: UITimeout.element))
    }
}
