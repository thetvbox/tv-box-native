import XCTest

/// Importing a tracker's export: TV Time's here, read exactly, through the review to the profile.
final class ImportHistoryUITests: XCTestCase {
    private let tvTime = "OfflineImportHistory.csv"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testATVTimeExportIsReviewedShowByShowThenCountsOnTheProfile() {
        let slow = [UILaunch.slowArgument, Fault.findShow]
        let app = XCUIApplication.openImport(file: tvTime, slow)
        app.buttons[AccessibilityID.ImportHistory.chooseFile].tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.ImportHistory.progress).appears(timeout: UITimeout.element))

        let summary = app.anyElement(AccessibilityID.ImportHistory.summary)
        XCTAssertTrue(summary.appears(timeout: UITimeout.navigation))
        XCTAssertTrue(summary.label.hasPrefix("5 episodes from 2 shows"))
        XCTAssertTrue(summary.label.contains("TV Time"))
        XCTAssertTrue(app.anyElement(AccessibilityID.ImportHistory.show(ShowID.severance)).label.contains("3 episodes, 1 without a date"))
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.find("Hometown Cha-Cha-Cha")].exists)

        app.saveImport(answering: "Mark as Date Unknown")
        XCTAssertTrue(app.element(containing: "Added 5 new episodes from 2 shows").appears(timeout: UITimeout.navigation))
        app.buttons[AccessibilityID.ImportHistory.done].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.done].disappears(timeout: UITimeout.element))
        app.buttons["Close"].firstMatch.tap()

        let totals = app.anyElement(AccessibilityID.Profile.watchTimeTotals)
        app.scroll(to: totals)
        app.buttons[AccessibilityID.Profile.watchTimePeriod].tap()
        app.buttons["All Time"].tapWhenReady()
        XCTAssertEqual(totals.label, "All Time: 4 hours, 5 episodes since 2024")
    }

    @MainActor
    func testAFailedImportKeepsTheReviewAndSomethingElseCanBeChosen() {
        let app = XCUIApplication.openImport(file: tvTime, [UILaunch.failArgument, Fault.importHistory])
        _ = app.importChosenFile()
        app.saveImport(answering: "Mark as Date Unknown")

        XCTAssertTrue(app.alerts["Couldn't Import"].appears(timeout: UITimeout.element))
        app.alerts.buttons.firstMatch.tap()
        app.buttons[AccessibilityID.ImportHistory.chooseAnother].tapWhenReady()
        _ = app.importChosenFile()
        app.saveImport(answering: "Mark as Date Unknown")

        XCTAssertTrue(app.element(containing: "Added 5 new episodes").appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testAFileWithNothingToReadSaysWhy() {
        let app = XCUIApplication.openImport(file: "Info.plist")
        app.buttons[AccessibilityID.ImportHistory.chooseFile].tap()

        let problem = app.anyElement(AccessibilityID.ImportHistory.unreadable)
        XCTAssertTrue(problem.appears())
        XCTAssertTrue(problem.label.contains("TV Box couldn't"))
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.chooseFile].isHittable)
    }
}
