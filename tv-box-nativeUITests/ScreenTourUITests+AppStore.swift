import XCTest

/// What App Store Connect shows: the screens a new member would care about, at the sizes it asks for, run by `verify.sh screens`.
private enum AppStoreShot {
    static let prefix = "appstore-"
    /// How long real posters and backdrops get to arrive from TMDB before a screenshot.
    static let artworkSeconds: TimeInterval = 5
    static let recapPages = 3
    /// The seasons marked seen on the import's show page.
    static let seasonsSeen = [1, 2]
}

extension ScreenTourUITests {
    /// The App Store's screenshots: the seeded library and friends with real TMDB artwork, showing 1.2's Picks, genres, and Smart Import.
    @MainActor
    func testAppStoreScreenshots() {
        let live = [UILaunch.liveCatalogArgument] + style
        let app = launch(UILaunch.Scenario.watching, [UILaunch.liveCatalogArgument])
        app.waitForHome()
        app.waitForHomeTile(ShowID.bear)
        captureForStore(app, "1-home")
        app.openSearch()
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.picks).buttons["Tune"].appears(timeout: UITimeout.navigation))
        XCTAssertTrue(app.element(containing: "Because you watched").appears(timeout: UITimeout.navigation))
        captureForStore(app, "2-search")
        storeGenres(app)
        storeSearch(app)
        storeImport()
        storeShow()

        captureForStore(UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: live), "5-activity")
        captureForStore(UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: live), "6-profile")
        let recap = UILaunch.recap(extraArguments: live)
        for page in 0..<AppStoreShot.recapPages {
            captureForStore(recap, "7-recap-\(page)")
            turnPage(recap)
        }
    }

    /// Browse by Genre's tiles filling the screen, then back up to the picks.
    @MainActor
    private func storeGenres(_ app: XCUIApplication) {
        app.scroll(to: app.buttons.matching(NSPredicate(format: "label == %@", "Kids")).firstMatch, limit: UITimeout.longPageSwipes)
        captureForStore(app, "2a-genres")
        app.scroll(to: app.buttons[AccessibilityID.Search.tunePicks], up: false, limit: UITimeout.longPageSwipes)
    }

    /// The picks being tuned, then a search in plain words, both on real shows.
    @MainActor
    private func storeSearch(_ app: XCUIApplication) {
        app.buttons[AccessibilityID.Search.tunePicks].tapWhenReady()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "More ")).firstMatch.tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Search.resetPicks].appears(timeout: UITimeout.navigation))
        captureForStore(app, "2b-tune")
        app.scroll(to: app.buttons[AccessibilityID.Search.picksBasedOn].firstMatch)
        captureForStore(app, "2b2-tune-services")
        app.navigationBars["Tune Picks"].buttons["Done"].tap()
        app.searchField().tapAndType("horror movies\n")
        XCTAssertTrue(app.otherElements[AccessibilityID.Search.results].appears(timeout: UITimeout.navigation))
        captureForStore(app, "2c-plain-words")
    }

    /// Smart Import opened from Search: one show found from its name, with some of its seasons picked.
    @MainActor
    private func storeImport() {
        let app = launch(
            UILaunch.Scenario.watching, [UILaunch.liveCatalogArgument, "-uitest-import-file", "OfflineImportName.txt"]
        )
        app.waitForHome()
        app.openSearch()
        XCTAssertTrue(app.element(containing: "Because you watched").appears(timeout: UITimeout.navigation))
        app.buttons[AccessibilityID.ImportHistory.openFromSearch].tapWhenReady()
        app.buttons[AccessibilityID.ImportHistory.chooseFile].tapWhenReady()
        XCTAssertTrue(app.staticTexts[AccessibilityID.ImportHistory.showcaseTitle].appears())
        for season in AppStoreShot.seasonsSeen { app.buttons[AccessibilityID.ImportHistory.season(season)].tapWhenReady() }
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.save].appears())
        captureForStore(app, "3-import")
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
        captureForStore(app, "4-show")
    }

    /// Lets the real artwork arrive, then keeps the screen under an App Store name.
    @MainActor
    private func captureForStore(_ app: XCUIApplication, _ name: String) {
        _ = XCTWaiter.wait(for: [XCTestExpectation(description: "Artwork arrives")], timeout: AppStoreShot.artworkSeconds)
        capture(app, AppStoreShot.prefix + name)
    }
}
