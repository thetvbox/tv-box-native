import XCTest

final class ImportHistoryUITests: XCTestCase {
    private let importFile = "-uitest-import-file"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Settings' Import Watch History, with the Files picker answered by the bundled TV Time export.
    @MainActor
    private func openImport(_ extraArguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: extraArguments)
        app.waitForHome()
        app.openSettings()
        let open = app.buttons[AccessibilityID.ImportHistory.open]
        app.scroll(to: open)
        open.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.chooseFile].appears(timeout: UITimeout.navigation))
        return app
    }

    @MainActor
    private func element(_ id: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    @MainActor
    func testATVTimeExportIsReviewedShowByShowThenCountsOnTheProfile() {
        let app = openImport([importFile, UILaunch.slowArgument, Fault.findShow, UILaunch.slowArgument, Fault.importHistory])
        app.buttons[AccessibilityID.ImportHistory.chooseFile].tap()
        XCTAssertTrue(element(AccessibilityID.ImportHistory.progress, in: app).appears(timeout: UITimeout.element))

        let summary = element(AccessibilityID.ImportHistory.summary, in: app)
        XCTAssertTrue(summary.appears(timeout: UITimeout.navigation))
        XCTAssertTrue(summary.label.hasPrefix("5 episodes from 2 shows"))
        XCTAssertTrue(summary.label.contains("TV Time"))
        XCTAssertTrue(element(AccessibilityID.ImportHistory.show(ShowID.severance), in: app).label.contains("3 episodes, 1 without a date"))
        XCTAssertTrue(app.staticTexts["Hometown Cha-Cha-Cha"].exists)

        let save = app.buttons[AccessibilityID.ImportHistory.save]
        save.tap()
        XCTAssertTrue(save.waits(for: \.isEnabled, toBe: false, timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Added 5 new episodes from 2 shows").appears(timeout: UITimeout.navigation))
        app.buttons[AccessibilityID.ImportHistory.done].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.done].disappears(timeout: UITimeout.element))
        app.buttons["Close"].firstMatch.tap()

        let totals = element(AccessibilityID.Profile.watchTimeTotals, in: app)
        app.scroll(to: totals)
        XCTAssertEqual(totals.label, "All Time: 5 episodes, 4 hours")
    }

    @MainActor
    func testAFailedImportKeepsTheReviewAndAnotherFileCanBeChosen() {
        let app = openImport([importFile, UILaunch.failArgument, Fault.importHistory])
        app.buttons[AccessibilityID.ImportHistory.chooseFile].tap()
        let save = app.buttons[AccessibilityID.ImportHistory.save]
        save.tapWhenReady()

        XCTAssertTrue(app.alerts["Couldn't Import"].appears(timeout: UITimeout.element))
        app.alerts.buttons.firstMatch.tap()
        app.buttons[AccessibilityID.ImportHistory.chooseAnother].tapWhenReady()
        XCTAssertTrue(element(AccessibilityID.ImportHistory.summary, in: app).appears(timeout: UITimeout.navigation))
        save.tapWhenReady()

        XCTAssertTrue(app.element(containing: "Added 5 new episodes").appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testAFileThatIsntAnExportSaysWhy() {
        let app = openImport(["-uitest-import-unreadable"])
        app.buttons[AccessibilityID.ImportHistory.chooseFile].tap()

        let problem = element(AccessibilityID.ImportHistory.unreadable, in: app)
        XCTAssertTrue(problem.appears(timeout: UITimeout.element))
        XCTAssertTrue(problem.label.contains("isn't a TV Time or Trakt export"))
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.chooseFile].isHittable)
    }
}
