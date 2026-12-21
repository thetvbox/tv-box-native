import XCTest

/// What App Store Connect shows: the screens a new member would care about, at the sizes it asks for, run by `verify.sh screens`.
private enum AppStoreShot {
    static let prefix = "appstore-"
    /// How long real posters and backdrops get to arrive from TMDB before a screenshot.
    static let artworkSeconds: TimeInterval = 5
    static let recapPages = 3
    /// The front page's first example, the one on screen before its row scrolls.
    static let askExample = 0
}

extension ScreenTourUITests {
    /// The App Store's screenshots: the seeded library and friends, with real shows and artwork from TMDB, leading with 1.2's additions.
    @MainActor
    func testAppStoreScreenshots() {
        let live = [UILaunch.liveCatalogArgument] + style
        let app = launch(UILaunch.Scenario.watching, [UILaunch.liveCatalogArgument, UILaunch.intelligenceArgument])
        app.waitForHome()
        app.waitForHomeTile(ShowID.bear)
        captureForStore(app, "1-home")
        app.openSearch()
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.picks).appears(timeout: UITimeout.navigation))
        captureForStore(app, "2-search")
        // "Short British mysteries", the first example, which the stand-in for Apple Intelligence reads as it's written.
        app.buttons[AccessibilityID.Search.askExample(AppStoreShot.askExample)].tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.askAnswer).appears(timeout: UITimeout.navigation))
        captureForStore(app, "3-ask")
        storeImport()
        storeShow()

        captureForStore(UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: live), "6-activity")
        captureForStore(UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: live), "7-profile")
        let recap = UILaunch.recap(extraArguments: live)
        for page in 0..<AppStoreShot.recapPages {
            captureForStore(recap, "8-recap-\(page)")
            turnPage(recap)
        }
    }

    /// Smart Import's review of a note, its shows found on TMDB.
    @MainActor
    private func storeImport() {
        let app = launch(UILaunch.Scenario.ready, [UILaunch.liveCatalogArgument, "-uitest-import-file", "OfflineImportNotes.txt"])
        app.waitForHome()
        app.openSettings()
        let open = app.buttons[AccessibilityID.ImportHistory.open]
        app.scroll(to: open)
        open.tap()
        app.buttons[AccessibilityID.ImportHistory.chooseFile].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.save].appears(timeout: UITimeout.navigation))
        captureForStore(app, "4-import")
    }

    /// The Bear's page, leading with its artwork.
    @MainActor
    private func storeShow() {
        let app = launch(UILaunch.Scenario.watching, [UILaunch.liveCatalogArgument])
        app.waitForHome()
        app.waitForHomeTile(ShowID.bear)
        app.buttons[AccessibilityID.Home.card(ShowID.bear)].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))
        // Once the page has moved to the next episode, back to the top, so the shot leads with the show's artwork.
        _ = XCTWaiter.wait(for: [XCTestExpectation(description: "Opens on the next episode")], timeout: UITimeout.stillness)
        app.scroll(to: app.buttons[AccessibilityID.ShowDetail.nowWatching], up: false)
        app.swipeDown(velocity: .fast)
        captureForStore(app, "5-show")
    }

    /// Lets the real artwork arrive, then keeps the screen under an App Store name.
    @MainActor
    private func captureForStore(_ app: XCUIApplication, _ name: String) {
        _ = XCTWaiter.wait(for: [XCTestExpectation(description: "Artwork arrives")], timeout: AppStoreShot.artworkSeconds)
        capture(app, AppStoreShot.prefix + name)
    }
}
