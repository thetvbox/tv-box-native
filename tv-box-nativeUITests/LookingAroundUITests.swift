import XCTest

/// The app before anyone has signed in on this iPhone, and what they tapped being there once they have an account.
final class LookingAroundUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ extraArguments: [String] = []) -> XCUIApplication {
        UILaunch.app(scenario: UILaunch.Scenario.browsing, extraArguments: extraArguments)
    }

    @MainActor
    private func assertAsked(_ app: XCUIApplication, _ words: String = "Sign in to keep track of Severance", line: UInt = #line) {
        XCTAssertTrue(app.staticTexts[words].appears(timeout: UITimeout.element), "Not asked to sign in", line: line)
        XCTAssertTrue(app.anyElement(AccessibilityID.SignIn.apple).exists, line: line)
    }

    @MainActor
    private func closeSheet(_ app: XCUIApplication) {
        let close = app.buttons[AccessibilityID.Visitor.close]
        close.tapWhenReady()
        XCTAssertTrue(close.disappears(timeout: UITimeout.element))
    }

    @MainActor
    func testStartingAShowSignsUpAndFindsItOnHome() {
        let app = launch()
        let start = app.buttons[AccessibilityID.Home.startShow(ShowID.severance)]
        start.tapWhenReady()
        assertAsked(app)
        closeSheet(app)
        XCTAssertTrue(start.isHittable, "Closing the sheet leaves the page as it was")

        start.tap()
        assertAsked(app)
        app.signUp()

        let severance = app.buttons[AccessibilityID.FirstPicks.show(ShowID.severance)]
        XCTAssertTrue(severance.appears(timeout: UITimeout.element))
        XCTAssertTrue(severance.isSelected, "What they signed up for is picked already")
        app.buttons[AccessibilityID.Form.submit].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Added Severance to Continue Watching").appears(timeout: UITimeout.element))
        app.waitForHomeTile(ShowID.severance)
        XCTAssertFalse(app.anyElement(AccessibilityID.Home.firstShows).exists)
    }

    @MainActor
    func testAShowsPageAsksForWhateverNeedsAnAccount() {
        let app = launch()
        app.openShow()
        for change in [AccessibilityID.ShowDetail.start, AccessibilityID.ShowDetail.watchlist] {
            app.buttons[change].tapWhenReady()
            assertAsked(app)
            closeSheet(app)
        }
        app.chooseFromOverflowMenu("Add to List…")
        assertAsked(app)
        closeSheet(app)

        app.buttons[AccessibilityID.ShowDetail.nextUp].tapWhenReady()
        app.buttons[AccessibilityID.ShowDetail.episodeMark].tapWhenReady()
        assertAsked(app)
        app.signUp()
        app.skipFirstPicks()

        // Search is where the show was found, so it's where they come back to it.
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.markNextUp].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.showLead.waitForLabel(containing: "Episode 2"))
    }

    @MainActor
    func testActivityAndProfileSayWhatTheyreForAndSignIn() {
        let app = launch()
        XCTAssertTrue(app.buttons[AccessibilityID.Visitor.signInBar].appears(timeout: UITimeout.element))
        app.openTab("Profile")
        app.buttons[AccessibilityID.Visitor.signIn].tapWhenReady()
        assertAsked(app, "Sign in to TV Box")
        closeSheet(app)

        app.openTab("Activity")
        XCTAssertTrue(app.element(containing: "See What Friends Watch").appears(timeout: UITimeout.element))
        app.openSearch()
        app.searchField().tapAndType("@ada")
        XCTAssertTrue(app.element(containing: "Sign in to look up people").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testLeavingBeforeMakingAnAccountGoesBackToLookingAround() {
        let app = launch()
        let bringIn = app.buttons[AccessibilityID.Home.importHistory]
        app.scroll(to: bringIn)
        bringIn.tap()
        assertAsked(app, "Sign in to TV Box")
        app.signInWithEmail()
        app.buttons[AccessibilityID.AccountSetup.cancel].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Visitor.signInBar].appears(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.Visitor.close].exists)
    }

    @MainActor
    func testOfflineItSaysSoAndTriesAgain() {
        let app = launch([UILaunch.failArgument, Fault.trending])
        app.retry(AccessibilityID.Home.retryFirstShows)
        XCTAssertTrue(app.buttons[AccessibilityID.Home.startShow(ShowID.severance)].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testSomeoneTooYoungCantLookAround() {
        let app = launch([UITestArgument.minor])
        XCTAssertTrue(app.element(containing: "TV Box Is for Adults").appears(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.AgeCheck.signOut].exists)
    }
}
