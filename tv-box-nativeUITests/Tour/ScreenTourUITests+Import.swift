import XCTest

extension ScreenTourUITests {
    /// Import from its first screen, through the review of some notes, to the date question and the end.
    @MainActor
    func testImportHistory() {
        let app = launch(UILaunch.Scenario.ready, [UITestArgument.importFile, "OfflineImportNotes.txt"])
        app.waitForHome()
        app.openSettings()
        let open = app.buttons[AccessibilityID.ImportHistory.open]
        app.scroll(to: open)
        open.tap()
        XCTAssertTrue(app.staticTexts["Add What You've Watched"].appears())
        capture(app, "46b-import")
        let choose = app.buttons[AccessibilityID.ImportHistory.chooseFile]
        // The largest words on the smallest screen push the choices below it.
        app.scroll(toExisting: choose)
        choose.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.save].appears(timeout: UITimeout.navigation))
        capture(app, "46d-import-review")
        app.buttons[AccessibilityID.ImportHistory.save].tap()
        XCTAssertTrue(app.buttons["Mark as Date Unknown"].appears())
        capture(app, "46e-import-dates")
        app.buttons["Mark as Date Unknown"].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.done].appears(timeout: UITimeout.navigation))
        capture(app, "46f-import-done")
    }

    /// A photo of a poster, from its glow to the show's page, a season picked, and finding another show by name.
    @MainActor
    func testImportAPoster() {
        // The first searches are slowed, so the reading screen stays up long enough to capture.
        let slow = Array(repeating: [UILaunch.slowArgument, Fault.searchShows], count: 2).flatMap(\.self)
        let app = launch(UILaunch.Scenario.ready, [UITestArgument.importFile, "OfflineImportPoster.png"] + slow)
        app.waitForHome()
        app.openSettings()
        let open = app.buttons[AccessibilityID.ImportHistory.open]
        app.scroll(to: open)
        open.tap()
        XCTAssertTrue(app.staticTexts["Add What You've Watched"].appears())
        let choose = app.buttons[AccessibilityID.ImportHistory.chooseFile]
        app.scroll(toExisting: choose)
        choose.tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.ImportHistory.progress).appears())
        capture(app, "46g-poster-reading")
        XCTAssertTrue(app.staticTexts[AccessibilityID.ImportHistory.showcaseTitle].appears())
        capture(app, "46h-poster-found")
        let season = app.buttons[AccessibilityID.ImportHistory.season(1)]
        app.scroll(to: season)
        season.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.save].appears())
        capture(app, "46i-poster-seasons")
        let notThis = app.buttons[AccessibilityID.ImportHistory.notThisShow]
        app.scroll(to: notThis, up: false)
        notThis.tap()
        app.buttons["Find Another Show…"].tapWhenReady()
        app.searchField().tapAndType("Slow")
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.result(ShowID.slowHorses)].appears())
        capture(app, "46j-find-show")
    }
}
