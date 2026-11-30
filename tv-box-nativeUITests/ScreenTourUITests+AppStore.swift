import XCTest

/// What App Store Connect shows: the screens a new member would care about, at the sizes it asks for, run by `verify.sh screens`.
private enum AppStoreShot {
    static let prefix = "appstore-"
    /// How long real posters and backdrops get to arrive from TMDB before a screenshot.
    static let artworkSeconds: TimeInterval = 5
    static let recapPages = 3
}

extension ScreenTourUITests {
    /// The App Store's screenshots: the seeded library and friends, with real shows and artwork from TMDB.
    @MainActor
    func testAppStoreScreenshots() {
        let live = [UILaunch.liveCatalogArgument] + style
        let app = launch(UILaunch.Scenario.watching, [UILaunch.liveCatalogArgument])
        app.waitForHome()
        app.waitForHomeTile(ShowID.bear)
        captureForStore(app, "1-home")
        app.buttons[AccessibilityID.Home.card(ShowID.bear)].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))
        captureForStore(app, "2-show")
        back(app)
        app.openSearch()
        captureForStore(app, "3-search")

        captureForStore(UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: live), "4-activity")
        captureForStore(UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: live), "5-profile")
        let recap = UILaunch.recap(extraArguments: live)
        let window = recap.windows.firstMatch
        for page in 0..<AppStoreShot.recapPages {
            captureForStore(recap, "6-recap-\(page)")
            // A long drag, which turns the page on an iPad's taller screen too, where a quick swipe falls short.
            window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
                .press(forDuration: 0.1, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)))
        }
    }

    /// Lets the real artwork arrive, then keeps the screen under an App Store name.
    @MainActor
    private func captureForStore(_ app: XCUIApplication, _ name: String) {
        _ = XCTWaiter.wait(for: [XCTestExpectation(description: "Artwork arrives")], timeout: AppStoreShot.artworkSeconds)
        capture(app, AppStoreShot.prefix + name)
    }
}
