import XCTest

/// What App Store Connect shows: the screens a new member would care about, at the sizes it asks for, run by `verify.sh screens`.
private enum AppStoreShot {
    static let prefix = "appstore-"
    /// How long real posters and backdrops get to arrive from TMDB before a screenshot.
    static let artworkSeconds: TimeInterval = 5
    static let recapPages = 3
    /// The seasons marked seen on the import's show page.
    static let seasonsSeen = [1, 2]
    /// The space between Search's field and what's brought up under it.
    static let gapUnderField: CGFloat = 16
    /// Room for Airing Soon's title between the bar and its first day.
    static let gapOverSchedule: CGFloat = 60

    /// A time zone where it's 9 in the morning now, so Home's greeting agrees with the 9:41 above it.
    static var morning: [String: String] {
        let hour = Calendar(identifier: .gregorian).dateComponents(in: .gmt, from: .now).hour ?? 0
        let behind = hour - 9
        // These zones' names count the hours behind Greenwich, up to 12.
        let hours = behind > 12 ? behind - 24 : behind
        return ["TZ": "Etc/GMT\(hours < 0 ? "" : "+")\(hours)"]
    }
}

extension ScreenTourUITests {
    /// The App Store's screenshots: the seeded library and friends with real TMDB artwork.
    @MainActor
    func testAppStoreScreenshots() {
        let live = [UITestArgument.liveCatalog] + style
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: live, environment: AppStoreShot.morning)
        app.waitForHome()
        app.waitForHomeTile(ShowID.bear)
        captureForStore(app, "1-home")
        app.openSearch()
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.picks).buttons["Tune"].appears(timeout: UITimeout.navigation))
        XCTAssertTrue(app.element(containing: "Because you watched").appears(timeout: UITimeout.navigation))
        captureForStore(app, "2-search")
        storeGenres(app)
        storeSearch(app)
        storeShow()
        storeStart()

        let crowd = [UITestArgument.crowd] + live
        captureForStore(UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: crowd), "5-activity")
        let recap = UILaunch.recap(extraArguments: live)
        for page in 0..<AppStoreShot.recapPages {
            captureForStore(recap, "7-recap-\(page)")
            turnPage(recap)
        }
    }

    /// Watch Time with a year behind it, brought just under the bar.
    @MainActor
    func testAppStoreProfile() {
        let year = [UITestArgument.liveCatalog, UITestArgument.fullYear] + style
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: year)
        XCTAssertTrue(app.anyElement(AccessibilityID.Profile.watchTimeTotals).appears(timeout: UITimeout.navigation))
        // An iPad shows the whole card already, beside the diary.
        if UIDevice.current.userInterfaceIdiom == .phone { drag(app, from: 0.82, to: 0.42) }
        captureForStore(app, "6-profile")
    }

    /// Airing Soon with real shows on their real days, brought just under the bar.
    @MainActor
    func testAppStoreAiringSoon() {
        let app = UILaunch.app(
            scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.liveCatalog, UITestArgument.airingNow] + style,
            environment: AppStoreShot.morning
        )
        app.waitForHome()
        app.waitForHomeTile(ShowID.bear)
        // The section arrives once TMDB has said when each show's next episode is.
        _ = XCTWaiter.wait(for: [XCTestExpectation(description: "Days arrive")], timeout: AppStoreShot.artworkSeconds)
        let schedule = app.anyElement(AccessibilityID.Home.airingSoon)
        app.scroll(toExisting: schedule)
        // Twice, since moving the page can shrink the bar's large title.
        for _ in 0..<2 {
            let window = app.windows.firstMatch.frame
            let distance = app.navigationBars.firstMatch.frame.maxY + AppStoreShot.gapOverSchedule - schedule.frame.minY
            drag(app, from: 0.6, to: max(0.6 + distance / window.height, 0.1))
        }
        captureForStore(app, "1b-airing-soon")
    }

    /// Browse by Genre's tiles filling the screen, then back up to the picks.
    @MainActor
    private func storeGenres(_ app: XCUIApplication) {
        app.scroll(to: app.buttons.matching(NSPredicate(format: "label == %@", "Kids")).firstMatch, limit: UITimeout.longPageSwipes)
        // An iPad's longer page is eased back until a whole shelf sits under the search field.
        if UIDevice.current.userInterfaceIdiom == .pad { drag(app, from: 0.5, to: 0.62) } else { bringGenresUnderTheField(app) }
        captureForStore(app, "2a-genres")
        let tune = app.buttons[AccessibilityID.Search.tunePicks]
        // Flung back up, since slow swipes don't reach the top of iPad's long page.
        for _ in 0..<UITimeout.longPageSwipes where !tune.isHittable { app.swipeDown(velocity: .fast) }
    }

    /// Starts the page at its heading, or at a whole row of tiles where iPhone Duo's shorter screen has passed the heading.
    @MainActor
    private func bringGenresUnderTheField(_ app: XCUIApplication) {
        // Twice, since pulling the page down can bring the large title back and move the field with it.
        for _ in 0..<2 {
            let field = app.searchFields.firstMatch.frame, heading = app.staticTexts["Browse by Genre"]
            let isAhead = heading.exists && heading.frame.minY > field.midY
            let top = isAhead ? heading : app.buttons["Documentary"]
            guard top.exists else { return }
            let distance = field.maxY + AppStoreShot.gapUnderField - top.frame.minY
            guard abs(distance) > AppStoreShot.gapUnderField / 2 else { return }
            drag(app, from: 0.5, to: 0.5 + distance / app.windows.firstMatch.frame.height)
        }
    }

    /// The picks being tuned, then a search in plain words, both on real shows.
    @MainActor
    private func storeSearch(_ app: XCUIApplication) {
        app.buttons[AccessibilityID.Search.tunePicks].tapWhenReady()
        app.button(startingWith: "More ").tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Search.resetPicks].appears(timeout: UITimeout.navigation))
        captureForStore(app, "2b-tune")
        app.scroll(to: app.buttons[AccessibilityID.Search.picksBasedOn].firstMatch)
        captureForStore(app, "2b2-tune-services")
        app.navigationBars["Tune Picks"].buttons["Done"].tap()
        app.searchField().tapAndType("horror movies\n")
        XCTAssertTrue(app.otherElements[AccessibilityID.Search.results].appears(timeout: UITimeout.navigation))
        captureForStore(app, "2c-plain-words")
    }

    /// Smart Import: one show found from its name, with some of its seasons picked.
    @MainActor
    func testAppStoreImport() {
        let app = launch(
            UILaunch.Scenario.watching, [UITestArgument.liveCatalog, UITestArgument.importFile, "OfflineImportName.txt"]
        )
        app.waitForHome()
        app.openSettings()
        // The sheet's rows come and go from the test's view while it slides in.
        app.waitForStillness()
        let open = app.buttons[AccessibilityID.ImportHistory.open]
        app.scroll(to: open)
        open.tap()
        app.buttons[AccessibilityID.ImportHistory.chooseFile].tapWhenReady()
        XCTAssertTrue(app.staticTexts[AccessibilityID.ImportHistory.showcaseTitle].appears())
        for season in AppStoreShot.seasonsSeen { app.buttons[AccessibilityID.ImportHistory.season(season)].tapWhenReady() }
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.save].appears())
        captureForStore(app, "3-import")
    }

    /// The Bear's page, leading with its artwork.
    @MainActor
    private func storeShow() {
        let app = launch(UILaunch.Scenario.watching, [UITestArgument.liveCatalog])
        app.waitForHome()
        app.waitForHomeTile(ShowID.bear)
        app.buttons[AccessibilityID.Home.card(ShowID.bear)].tap()
        XCTAssertTrue(app.showLead.waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))
        captureForStore(app, "4-show")
    }

    /// A show saved for later, its page led by Start Watching.
    @MainActor
    private func storeStart() {
        let app = launch(UILaunch.Scenario.watching, [UITestArgument.liveCatalog])
        app.waitForHome()
        let watchlist = app.anyElement(AccessibilityID.Home.watchlist)
        app.scroll(to: watchlist)
        watchlist.button(containing: "Slow Horses").tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.start].appears(timeout: UITimeout.element))
        captureForStore(app, "4b-start")
    }

    /// Moves the page by exactly the distance dragged, in shares of the window's height.
    @MainActor
    private func drag(_ app: XCUIApplication, from start: CGFloat, to end: CGFloat) {
        let window = app.windows.firstMatch
        window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: start)).press(
            forDuration: 0.1, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: end)),
            withVelocity: .slow, thenHoldForDuration: 0.5
        )
        app.waitForStillness()
    }

    /// Lets the real artwork arrive, then keeps the screen under an App Store name.
    @MainActor
    private func captureForStore(_ app: XCUIApplication, _ name: String) {
        _ = XCTWaiter.wait(for: [XCTestExpectation(description: "Artwork arrives")], timeout: AppStoreShot.artworkSeconds)
        capture(app, AppStoreShot.prefix + name)
    }
}
