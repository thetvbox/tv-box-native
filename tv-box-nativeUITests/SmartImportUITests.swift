import XCTest

/// Importing anything else: notes, a spreadsheet, a screenshot, PDFs, and Paste, read with TV Box's rules and checked on TMDB.
final class SmartImportUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testNotesAreCheckedShowByShowAndAskOnceAboutDates() {
        let app = XCUIApplication.openImport(file: "OfflineImportNotes.txt", [UILaunch.slowArgument, Fault.searchShows])
        app.buttons[AccessibilityID.ImportHistory.chooseFile].tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.ImportHistory.progress).appears(timeout: UITimeout.element))
        let summary = app.anyElement(AccessibilityID.ImportHistory.summary)
        XCTAssertTrue(summary.appears(timeout: UITimeout.navigation))
        XCTAssertTrue(summary.label.hasPrefix("13 episodes from 4 shows"))
        XCTAssertTrue(app.anyElement(AccessibilityID.ImportHistory.show(ShowID.severance)).label.contains("3 episodes, no dates"))
        XCTAssertTrue(app.staticTexts["Zyxwv Quest"].exists)

        let check = app.buttons[AccessibilityID.ImportHistory.check(ShowID.slowHorses)]
        // Not scrolled to: iOS 18 calls a menu in a list's row unhittable, though it opens at a tap.
        check.tapWhenReady()
        app.buttons["Slow Horses: Origins"].tapWhenReady()
        XCTAssertTrue(app.anyElement(AccessibilityID.ImportHistory.show(ShowID.slowHorsesOrigins)).appears(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.ImportHistory.check(ShowID.slowHorsesOrigins)].exists)
        let addShogun = app.buttons[AccessibilityID.ImportHistory.add(ShowID.shogun)]
        addShogun.tapWhenReady()
        app.buttons["Every Episode"].tapWhenReady()
        XCTAssertTrue(addShogun.disappears(timeout: UITimeout.element))

        app.saveImport(answering: "Choose a Date…")
        app.buttons[AccessibilityID.ImportHistory.importOnDay].tapWhenReady()
        XCTAssertTrue(app.element(containing: "from 5 shows").appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testASpreadsheetIsReadByItsColumnsWithItsDates() {
        let app = XCUIApplication.openImport(file: "OfflineImportSpreadsheet.xlsx")
        let summary = app.importChosenFile()
        XCTAssertTrue(summary.label.hasPrefix("4 episodes from 2 shows"))

        app.saveImport()

        XCTAssertTrue(app.element(containing: "Added 4 new episodes from 2 shows").appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testAScreenshotIsReadForItsText() {
        let app = XCUIApplication.openImport(file: "OfflineImportScreenshot.png")
        XCTAssertTrue(app.importChosenFile().label.hasPrefix("2 episodes from 2 shows"))
    }

    @MainActor
    func testAPDFIsReadForItsTextAndAScannedOneForItsPictures() {
        let list = XCUIApplication.openImport(file: "OfflineImportList.pdf")
        XCTAssertTrue(list.importChosenFile().label.hasPrefix("2 episodes from 1 show"))
        list.terminate()

        let scan = XCUIApplication.openImport(file: "OfflineImportScan.pdf")
        XCTAssertTrue(scan.importChosenFile().label.hasPrefix("2 episodes from 2 shows"))
    }

    @MainActor
    func testPastedTextAndAPastedScreenshotAreReadTogether() {
        let app = XCUIApplication.openImport(file: nil, [UITestArgument.importPaste])
        app.buttons["Paste"].firstMatch.tap()

        let summary = app.anyElement(AccessibilityID.ImportHistory.summary)
        XCTAssertTrue(summary.appears(timeout: UITimeout.navigation))
        XCTAssertTrue(summary.label.hasPrefix("5 episodes from 4 shows"))
        let check = app.buttons[AccessibilityID.ImportHistory.check(ShowID.slowHorses)]
        // Not scrolled to: iOS 18 calls a menu in a list's row unhittable, though it opens at a tap.
        check.tapWhenReady()
        app.buttons["Slow Horses Is Right"].tapWhenReady()
        XCTAssertTrue(check.disappears(timeout: UITimeout.element))
    }
}
