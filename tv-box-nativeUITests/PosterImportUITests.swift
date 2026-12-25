import XCTest

/// Adding a show from a photo of its poster: only that show comes in, and the member says how much they've seen.
final class PosterImportUITests: XCTestCase {
    private let poster = "OfflineImportPoster.png"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// The poster's show, once the photo has been read.
    @MainActor
    private func openPoster(_ arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication.openImport(file: poster, arguments)
        app.buttons[AccessibilityID.ImportHistory.chooseFile].tap()
        let title = app.staticTexts[AccessibilityID.ImportHistory.showcaseTitle]
        XCTAssertTrue(title.appears(timeout: UITimeout.element))
        XCTAssertEqual(title.label, "Shōgun")
        return app
    }

    @MainActor
    func testAPosterIsItsShowAloneAndItsSeasonsAreAddedOncePicked() {
        let app = openPoster()
        XCTAssertFalse(app.element(containing: "Rotten Tomatoes").exists)
        XCTAssertFalse(app.element(containing: "TO THE LAST BREATH").exists)
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.saveForLater].exists, "Nothing counts as watched yet")

        let season = app.buttons[AccessibilityID.ImportHistory.season(1)]
        app.scroll(to: season)
        season.tap()
        let add = app.buttons[AccessibilityID.ImportHistory.save]
        XCTAssertTrue(add.appears(timeout: UITimeout.element))
        XCTAssertEqual(add.label, "Add 10 Episodes")
        season.tap()
        XCTAssertTrue(add.disappears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.ImportHistory.allSeasons].tap()

        app.saveImport(answering: "Mark as Date Unknown")
        XCTAssertTrue(app.element(containing: "Added 10 new episodes of Shōgun").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAShowNotSeenYetGoesToTheWatchlistAndMoreCanBeAdded() {
        let app = openPoster()
        app.buttons[AccessibilityID.ImportHistory.saveForLater].tap()

        XCTAssertTrue(app.element(containing: "Shōgun is on your watchlist").appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.ImportHistory.addMore].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.chooseFile].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAWrongShowIsSwappedForOneFoundByName() {
        let app = openPoster()
        app.buttons[AccessibilityID.ImportHistory.notThisShow].tap()
        app.buttons["Find Another Show…"].tapWhenReady()
        app.searchField().tapAndType("Andor")
        app.buttons[AccessibilityID.ImportHistory.result(ShowID.andor)].tapWhenReady()

        let title = app.staticTexts[AccessibilityID.ImportHistory.showcaseTitle]
        XCTAssertTrue(title.waits(for: \.label, toBe: "Andor", timeout: UITimeout.element))
    }

    @MainActor
    func testAShowOnlyNamedCanBeSwappedForOneWithAnAlikeName() {
        let app = XCUIApplication.openImport(file: "OfflineImportName.txt")
        app.buttons[AccessibilityID.ImportHistory.chooseFile].tap()
        let title = app.staticTexts[AccessibilityID.ImportHistory.showcaseTitle]
        XCTAssertTrue(title.waits(for: \.label, toBe: "Slow Horses", timeout: UITimeout.element))
        app.buttons[AccessibilityID.ImportHistory.notThisShow].tap()
        app.buttons["Slow Horses: Origins"].tapWhenReady()
        XCTAssertTrue(title.waits(for: \.label, toBe: "Slow Horses: Origins", timeout: UITimeout.element))
    }

    @MainActor
    func testHoldingASeasonMarksEverySeasonUpToIt() {
        let app = openPoster()
        let season = app.buttons[AccessibilityID.ImportHistory.season(1)]
        app.scroll(to: season)
        season.press(forDuration: UITimeout.longPress)
        app.buttons["Seen Up to Season 1"].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.save].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testSeasonsThatDontLoadSaySoAndCanBeTriedAgain() {
        let season = "seasonDetail(showID:seasonNumber:)\(ShowID.shogun)"
        let app = openPoster(Array(repeating: [UILaunch.failArgument, season], count: 2).flatMap(\.self))
        let every = app.buttons[AccessibilityID.ImportHistory.allSeasons]
        app.scroll(to: every)
        every.tap()

        XCTAssertTrue(app.alerts["Couldn't Load"].appears(timeout: UITimeout.element))
        app.alerts.buttons.firstMatch.tap()
        every.tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.save].appears(timeout: UITimeout.element))
    }
}
