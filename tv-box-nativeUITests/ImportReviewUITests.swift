import XCTest

/// The review of several shows: answering for each or all at once, their seasons, the watchlist, and names that need finding.
final class ImportReviewUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// A pasted list of names, opened from Search.
    @MainActor
    private func openNames() -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: ["-uitest-import-file", "OfflineImportNames.txt"])
        app.waitForHome()
        app.openSearch()
        app.buttons[AccessibilityID.ImportHistory.openFromSearch].tapWhenReady()
        app.buttons[AccessibilityID.ImportHistory.chooseFile].tapWhenReady()
        let summary = app.anyElement(AccessibilityID.ImportHistory.summary)
        XCTAssertTrue(summary.appears(timeout: UITimeout.element))
        XCTAssertTrue(summary.label.hasPrefix("Found 3 shows"))
        return app
    }

    @MainActor
    func testNamedShowsAreAnsweredOneByOneThenAllTogether() {
        let app = openNames()
        XCTAssertFalse(app.buttons[AccessibilityID.ImportHistory.save].isEnabled)
        app.buttons[AccessibilityID.ImportHistory.add(ShowID.severance)].tap()
        app.buttons["Choose Seasons…"].tapWhenReady()
        app.buttons[AccessibilityID.ImportHistory.season(1)].tapWhenReady()
        app.buttons[AccessibilityID.ImportHistory.seasonsDone].tap()
        let severance = app.buttons[AccessibilityID.ImportHistory.show(ShowID.severance)]
        XCTAssertTrue(severance.appears(timeout: UITimeout.element))
        XCTAssertTrue(severance.label.contains("9 episodes"))

        app.buttons[AccessibilityID.ImportHistory.add(ShowID.andor)].tap()
        app.buttons["Leave Out"].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.add(ShowID.andor)].disappears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.ImportHistory.add(ShowID.bear)].tap()
        app.buttons["Add to Watchlist"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Saved for later").appears(timeout: UITimeout.element))

        app.saveImport(answering: "Mark as Date Unknown")
        XCTAssertTrue(app.element(containing: "Added 9 new episodes of Severance").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "The Bear is on your watchlist").exists)
    }

    @MainActor
    func testSeveralPicturesAreReadTogether() {
        let app = XCUIApplication.openImport(
            file: "OfflineImportPoster.png,OfflineImportScreenshot.png", [UILaunch.slowArgument, Fault.searchShows]
        )
        _ = app.importChosenFile()
        XCTAssertTrue(app.anyElement(AccessibilityID.ImportHistory.show(ShowID.bear)).exists)
        XCTAssertFalse(app.element(containing: "Couldn't Find").exists, "A heading isn't a show")
        XCTAssertTrue(app.element(containing: "Shōgun").exists)
    }

    @MainActor
    func testMoviesInASpreadsheetAreLeftOutAndCounted() {
        let app = XCUIApplication.openImport(file: "OfflineImportMovies.csv")
        XCTAssertTrue(app.importChosenFile().label.hasPrefix("2 episodes from 2 shows"))
        XCTAssertTrue(app.element(containing: "Left out 1 title").exists)
        XCTAssertFalse(app.element(containing: "Inception").exists)
    }

    @MainActor
    func testEveryNamedShowGoesToTheWatchlistAtOnce() {
        let app = openNames()
        app.buttons[AccessibilityID.ImportHistory.addEvery].tap()
        app.buttons["Add to Watchlist"].tapWhenReady()
        let save = app.buttons[AccessibilityID.ImportHistory.save]
        XCTAssertTrue(save.waits(for: \.label, toBe: "Add 3 Shows to Watchlist", timeout: UITimeout.element))
        save.tap()
        XCTAssertTrue(app.element(containing: "3 shows are on your watchlist").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testANameThatWasntFoundIsLookedForAndOneMoreShowAdded() {
        let failing = Array(repeating: [UILaunch.passArgument, Fault.searchShows], count: 6).flatMap(\.self)
        let app = XCUIApplication.openImport(file: "OfflineImportNotes.txt", failing + [UILaunch.failArgument, Fault.searchShows])
        _ = app.importChosenFile()
        let find = app.buttons[AccessibilityID.ImportHistory.find("Zyxwv Quest")]
        // Lifted clear of the Import button first, which takes the taps meant for a row beneath it.
        app.swipeUp()
        app.scroll(to: find)
        find.tap()
        app.buttons[AccessibilityID.ImportHistory.searchAgain].tapWhenReady()
        XCTAssertTrue(app.element(containing: "No Results").appears(timeout: UITimeout.element))
        app.searchField().buttons.firstMatch.tap()
        app.searchField().tapAndType("Origins")
        app.buttons[AccessibilityID.ImportHistory.result(ShowID.slowHorsesOrigins)].tapWhenReady()
        XCTAssertTrue(find.disappears(timeout: UITimeout.element))

        let another = app.buttons[AccessibilityID.ImportHistory.addAnother]
        // The page is still settling as the search sheet and its keyboard leave.
        app.waitForStillness()
        app.swipeUp()
        app.waitForStillness()
        app.scroll(to: another)
        another.tap()
        XCTAssertTrue(app.searchField().exists)
        app.buttons["Cancel"].firstMatch.tap()
        XCTAssertTrue(another.appears(timeout: UITimeout.element))
    }
}
