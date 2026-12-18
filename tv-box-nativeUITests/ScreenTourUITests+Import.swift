import XCTest

extension ScreenTourUITests {
    /// Import Watch History from its first screen through the review to the end, with the bundled TV Time export.
    @MainActor
    func testImportHistory() {
        let app = launch(UILaunch.Scenario.ready, ["-uitest-import-file"])
        app.waitForHome()
        app.openSettings()
        let open = app.buttons[AccessibilityID.ImportHistory.open]
        app.scroll(to: open)
        open.tap()
        let choose = app.buttons[AccessibilityID.ImportHistory.chooseFile]
        XCTAssertTrue(choose.appears())
        capture(app, "46b-import")
        choose.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.save].appears(timeout: UITimeout.navigation))
        capture(app, "46c-import-review")
        app.buttons[AccessibilityID.ImportHistory.save].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.done].appears(timeout: UITimeout.navigation))
        capture(app, "46d-import-done")
    }
}
