import XCTest

extension ScreenTourUITests {
    /// Import from its first screen, through reading notes and the review, to the date question and the end.
    @MainActor
    func testImportHistory() {
        // Every search is slowed, so the reading screen stays up long enough to capture.
        let slow = Array(repeating: [UILaunch.slowArgument, Fault.searchShows], count: 6).flatMap(\.self)
        let notes = ["-uitest-import-file", "OfflineImportNotes.txt"] + slow
        let app = launch(UILaunch.Scenario.ready, notes)
        app.waitForHome()
        app.openSettings()
        let open = app.buttons[AccessibilityID.ImportHistory.open]
        app.scroll(to: open)
        open.tap()
        let choose = app.buttons[AccessibilityID.ImportHistory.chooseFile]
        XCTAssertTrue(choose.appears())
        capture(app, "46b-import")
        choose.tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.ImportHistory.progress).appears())
        capture(app, "46c-import-reading")
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.save].appears(timeout: UITimeout.navigation))
        capture(app, "46d-import-review")
        app.buttons[AccessibilityID.ImportHistory.save].tap()
        XCTAssertTrue(app.buttons["Mark as Date Unknown"].appears())
        capture(app, "46e-import-dates")
        app.buttons["Mark as Date Unknown"].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.done].appears(timeout: UITimeout.navigation))
        capture(app, "46f-import-done")
    }
}
