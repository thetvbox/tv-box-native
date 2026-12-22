import XCTest

/// The tour's settings from verify.sh, the names its attachments go by, and what it types and drags.
private enum Tour {
    static let appearance = "TVBOX_TOUR_APPEARANCE"
    static let textSize = "TVBOX_TOUR_TEXT"
    static let dark = "dark"
    static let largest = "largest"
    static let larger = "larger"
    static let screenPrefix = "screen-"
    static let treePrefix = "tree-"
    static let auditPrefix = "audit-"
    static let cutPrefix = "cut-"
    static let searchQuery = "s"
    static let email = "ada@example.com"
    static let birthdayYear = "1990"
    static let yearWheel = 2
    static let dragStart = CGVector(dx: 0.5, dy: 0.85)
    static let dragEnd = CGVector(dx: 0.5, dy: 0.15)
    static let dragPressSeconds: TimeInterval = 0.1
}

/// Walks every screen, keeping a screenshot, VoiceOver's accessibility tree, and audit findings of each, for `verify.sh screens`.
final class ScreenTourUITests: XCTestCase {
    private var settings: [String: String] { ProcessInfo.processInfo.environment }

    override func setUp() async throws {
        try XCTSkipIf(settings[Tour.appearance] == nil, "The screen tour runs only from verify.sh screens")
        continueAfterFailure = true
    }

    @MainActor
    func testSigningIn() {
        let app = launch(UILaunch.Scenario.signedOut)
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears())
        capture(app, "01-welcome")
        app.buttons[AccessibilityID.SignIn.email].tapWhenReady()
        XCTAssertTrue(app.textFields[AccessibilityID.Form.emailField].appears())
        capture(app, "02-email")
        app.textFields[AccessibilityID.Form.emailField].tapAndType(Tour.email)
        app.buttons[AccessibilityID.Form.emailSubmit].tap()
        XCTAssertTrue(app.textFields[AccessibilityID.Form.codeField].appears())
        capture(app, "03-code")

        let policy = launch(UILaunch.Scenario.signedOut)
        policy.links[LegalLink.privacy].tapWhenReady()
        XCTAssertTrue(policy.navigationBars["Privacy Policy"].appears())
        capture(policy, "04-privacy-policy")
    }

    @MainActor
    func testSettingUpTheAccount() {
        let app = launch(UILaunch.Scenario.needsAccount)
        XCTAssertTrue(app.textFields[AccessibilityID.AccountSetup.usernameField].appears())
        capture(app, "05-create-account")
        app.fillInNewAccount(username: "ada")
        capture(app, "06-create-account-filled")
        app.scroll(to: app.buttons[AccessibilityID.AccountSetup.link])
        app.buttons[AccessibilityID.AccountSetup.link].tap()
        XCTAssertTrue(app.textFields[AccessibilityID.Form.emailField].appears())
        capture(app, "07-link-account")

        let onboarding = launch(UILaunch.Scenario.onboarding)
        XCTAssertTrue(onboarding.textFields[AccessibilityID.Onboarding.firstName].appears())
        capture(onboarding, "08-onboarding-name")
        onboarding.textFields[AccessibilityID.Onboarding.firstName].tapAndType("Ada")
        onboarding.textFields[AccessibilityID.Onboarding.lastName].tapAndType("Lovelace")
        onboarding.buttons[AccessibilityID.Onboarding.advance].tapWhenReady()
        XCTAssertTrue(onboarding.datePickers[AccessibilityID.Onboarding.birthdayPicker].appears())
        capture(onboarding, "09-onboarding-birthday")
        onboarding.pickerWheels.element(boundBy: Tour.yearWheel).adjust(toPickerWheelValue: Tour.birthdayYear)
        onboarding.buttons[AccessibilityID.Onboarding.advance].tapWhenReady()
        XCTAssertTrue(onboarding.textFields[AccessibilityID.Onboarding.displayName].appears())
        capture(onboarding, "10-onboarding-display-name")
    }

    @MainActor
    func testHome() {
        let empty = launch(UILaunch.Scenario.ready)
        empty.waitForHome()
        capture(empty, "11-home-empty")

        let app = launch(UILaunch.Scenario.watching, [UILaunch.airingArgument])
        app.waitForHome()
        app.waitForHomeTile(ShowID.bear)
        captureContinueWatching(app)
        app.scroll(toExisting: app.otherElements[AccessibilityID.Home.airingSoon])
        capture(app, "13-home-coming-up")
        let seeAll = app.buttons[AccessibilityID.Home.watchlistSeeAll]
        app.scroll(to: seeAll)
        app.swipeUp(velocity: .slow)
        capture(app, "14-home-watchlist-and-lists")
        seeAll.tap()
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Watchlist.screen].appears())
        capture(app, "15-watchlist")
        back(app)

        let menu = launch(UILaunch.Scenario.watching)
        menu.waitForHome()
        menu.buttons[AccessibilityID.Home.card(ShowID.bear)].press(forDuration: UITimeout.longPress)
        XCTAssertTrue(menu.buttons["Watched On…"].appears())
        capture(menu, "16-home-card-menu")
        menu.buttons["Watched On…"].tap()
        XCTAssertTrue(menu.buttons[AccessibilityID.WatchDate.save].appears())
        capture(menu, "17-watch-date")
        menu.buttons[AccessibilityID.WatchDate.save].tap()
        menu.buttons[AccessibilityID.Notifications.bell].tapWhenReady()
        XCTAssertTrue(menu.navigationBars["Notifications"].appears())
        capture(menu, "18-notifications")

        let failed = launch(UILaunch.Scenario.watching, [UILaunch.failArgument, Fault.home])
        XCTAssertTrue(failed.buttons[AccessibilityID.Home.retry].appears())
        capture(failed, "19-home-failed")
    }

    @MainActor
    func testShowDetail() {
        let app = launch(UILaunch.Scenario.watching)
        app.waitForHome()
        app.openShow()
        capture(app, "20-show")
        let window = app.windows.firstMatch
        window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
            .press(forDuration: 0.1, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)))
        app.waitForStillness()
        capture(app, "21-show-progress")
        let details = app.buttons[AccessibilityID.ShowDetail.episodeDetails(season: 2, number: 1)]
        app.scroll(to: details, limit: UITimeout.longPageSwipes)
        capture(app, "22-show-episodes")
        app.waitForStillness()
        details.tap()
        XCTAssertTrue(app.element(containing: "Watched by the Group").appears())
        capture(app, "22a-episode-sheet")
        app.buttons["Close"].tap()
        let group = app.buttons[AccessibilityID.ShowDetail.groupScore]
        app.scroll(to: group, up: false)
        group.tap()
        XCTAssertTrue(app.navigationBars["Group Ratings"].appears())
        capture(app, "22b-group-ratings")
        app.buttons["Close"].tap()

        app.buttons[AccessibilityID.ShowDetail.catchUp].firstMatch.tap()
        XCTAssertTrue(app.element(containing: "Helly wants out").appears())
        capture(app, "23-catch-up")
        app.buttons["Close"].tap()

        // Above the group's score, so a short screen scrolls back up to it.
        app.scroll(to: app.buttons[AccessibilityID.ShowDetail.streaming], up: false)
        app.buttons[AccessibilityID.ShowDetail.streaming].tap()
        XCTAssertTrue(app.searchFields.firstMatch.appears())
        capture(app, "24-provider-picker")
        app.buttons["Close"].tap()

        app.scroll(to: app.buttons[AccessibilityID.ShowDetail.lists], up: false)
        app.buttons[AccessibilityID.ShowDetail.lists].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.newList].appears())
        capture(app, "25-list-picker")
    }

    @MainActor
    func testSearch() {
        let app = launch(UILaunch.Scenario.watching)
        app.waitForHome()
        app.openSearch()
        capture(app, "26-search")
        app.scroll(to: app.descendants(matching: .any)[AccessibilityID.Search.leaving].firstMatch)
        capture(app, "26a-search-charts")
        app.scroll(to: app.otherElements[AccessibilityID.Search.trending])
        capture(app, "26b-search-trending")
        let apple = app.buttons[AccessibilityID.Search.serviceChip("apple")]
        app.scroll(to: apple, up: false)
        // Down clear of the search field, which would take the tap from a chip left under it.
        app.swipeDown(velocity: .slow)
        apple.tapWhenReady()
        XCTAssertTrue(apple.waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))
        capture(app, "26c-search-apple-tv")
        app.searchField().tapAndType(Tour.searchQuery)
        XCTAssertTrue(app.otherElements[AccessibilityID.Search.results].appears())
        capture(app, "27-search-results")
        app.buttons[AccessibilityID.Search.filters].firstMatch.tapWhenReady()
        capture(app, "28-search-filters")

        let browse = launch(UILaunch.Scenario.watching)
        browse.waitForHome()
        browse.openSearch()
        let drama = browse.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Drama")).firstMatch
        browse.scroll(to: drama)
        browse.waitForStillness()
        capture(browse, "26d-search-genres")
        browse.scroll(to: drama)
        drama.tap()
        XCTAssertTrue(browse.otherElements[AccessibilityID.Search.browse].appears(timeout: UITimeout.element))
        capture(browse, "28a-search-genre")
    }

    @MainActor
    func testActivity() {
        let empty = UILaunch.activity(scenario: UILaunch.Scenario.ready, extraArguments: style)
        capture(empty, "29-activity-empty")

        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: style)
        app.scroll(to: app.element(containing: "Grace Hopper rated Slow Horses"), limit: UITimeout.longPageSwipes)
        capture(app, "30-activity")
        openWatchingNow(app)
        capture(app, "31-watching-now")
        captureActivityFilters(app)
    }

    @MainActor
    func testProfile() {
        let empty = UILaunch.profile(scenario: UILaunch.Scenario.ready, extraArguments: style)
        capture(empty, "32-profile-empty")

        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: style)
        capture(app, "33-profile")
        app.scroll(to: app.buttons[AccessibilityID.Profile.library("watchlist")], limit: UITimeout.longPageSwipes)
        capture(app, "33a-profile-diary")
        app.scroll(to: app.buttons[AccessibilityID.Profile.library("dropped")], limit: UITimeout.longPageSwipes)
        capture(app, "33b-profile-shelves")
        app.scroll(to: app.buttons[AccessibilityID.Profile.library("ratings")], up: false, limit: UITimeout.longPageSwipes)
        app.showSection("Ratings")
        capture(app, "33c-ratings")
        back(app)
        app.showSection("Diary")
        capture(app, "34-profile-diary")
        back(app)
        // Above the diary, so a short screen scrolls back up to it.
        app.showSection("Finished", up: false)
        capture(app, "35-profile-history")
        app.buttons[AccessibilityID.Profile.historyFilter].tap()
        XCTAssertTrue(app.buttons["Done"].appears())
        capture(app, "36-history-filters")
        app.buttons["Done"].tap()
        back(app)
        app.openProfileList("Weekend Binges")
        XCTAssertTrue(app.buttons[AccessibilityID.ListDetail.share].appears())
        capture(app, "37-list")
    }

    @MainActor
    func testPeople() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: style)
        app.buttons[AccessibilityID.Profile.followers].tap()
        capture(app, "38-followers")
        back(app)
        app.buttons[AccessibilityID.Profile.members].tapWhenReady()
        let ada = app.element(containing: "Ada Lovelace")
        XCTAssertTrue(ada.appears())
        capture(app, "39-members")
        app.scroll(to: ada, up: false)
        ada.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.compare].appears())
        capture(app, "40-member-profile")
        app.buttons[AccessibilityID.MemberProfile.compare].tap()
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Compare.match].waitForValue("72%"))
        capture(app, "41-compare")
        back(app)
        app.showSection("Diary")
        let andor = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Andor")).firstMatch
        app.scroll(to: andor)
        andor.tap()
        XCTAssertTrue(app.element(containing: "Rewatched").appears())
        capture(app, "42-show-diary")
    }

    @MainActor
    func testSettings() {
        let app = launch(UILaunch.Scenario.watching, UILaunch.updatedArguments)
        app.waitForHome()
        XCTAssertTrue(app.buttons[AccessibilityID.Settings.whatsNewContinue].appears())
        capture(app, "43-whats-new")
        app.buttons[AccessibilityID.Settings.whatsNewContinue].tap()
        app.openSettings()
        capture(app, "44-settings")
        let credits = app.buttons[AccessibilityID.Settings.credits]
        app.scroll(to: credits)
        capture(app, "45-settings-about")
        app.scroll(to: credits)
        credits.tap()
        capture(app, "46-credits")
        back(app)
        let report = app.buttons[AccessibilityID.Settings.reportProblem]
        app.scroll(to: report, up: false, limit: UITimeout.longPageSwipes)
        report.tap()
        XCTAssertTrue(app.textFields[AccessibilityID.Settings.reportTitle].appears())
        capture(app, "46a-report-problem")

        let locked = launch(UILaunch.Scenario.locked)
        locked.waitForLockScreen()
        capture(locked, "47-lock")
    }
}

extension ScreenTourUITests {
    @MainActor
    func testYearInReview() {
        let app = UILaunch.recap(extraArguments: style)
        capture(app, "48-recap-opening")
        let sharing = app.recapPage("sharing")
        for page in 49..<(49 + UITimeout.swipes) where !sharing.exists {
            turnPage(app)
            capture(app, "\(page)-recap")
        }
    }

    /// Watching Now's filter sheet, from the button in reach (Activity's waits under the page), then the chips for the person picked.
    @MainActor
    func captureActivityFilters(_ app: XCUIApplication) {
        app.buttons.matching(identifier: AccessibilityID.Activity.filters).allElementsBoundByIndex.first(where: \.isHittable)?.tap()
        // The tour's feed is Following, where Grace is the friend watching.
        let grace = app.buttons[AccessibilityID.Choice.person("Grace Hopper")]
        XCTAssertTrue(grace.appears())
        capture(app, "31a-activity-filters")
        grace.tap()
        app.buttons["Done"].tapWhenReady()
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Activity.appliedFilters].firstMatch.appears())
        capture(app, "31b-activity-filtered")
    }

    /// The appearance and text size this run of the tour is for.
    var style: [String] {
        (settings[Tour.appearance] == Tour.dark ? UILaunch.darkModeArguments : [])
            + (settings[Tour.textSize] == Tour.largest ? UILaunch.largestTextArguments : [])
            + (settings[Tour.textSize] == Tour.larger ? UILaunch.largerTextArguments : [])
    }

    @MainActor
    func launch(_ scenario: String, _ extra: [String] = []) -> XCUIApplication {
        UILaunch.app(scenario: scenario, extraArguments: extra + style)
    }

    /// Keeps what the screen shows, what VoiceOver reads on it, and what the accessibility audit finds there.
    @MainActor
    func capture(_ app: XCUIApplication, _ name: String) {
        app.waitForStillness()
        let screen = app.screenshot()
        let shot = XCTAttachment(screenshot: screen)
        shot.name = Tour.screenPrefix + name
        keep(shot)
        let tree = app.debugDescription
        keep(XCTAttachment(string: tree), named: Tour.treePrefix + name)
        let cut = (try? CutOffText.lines(in: screen, written: tree)) ?? ["The text couldn't be read"]
        keep(XCTAttachment(string: cut.map { $0 + "\n" }.joined()), named: Tour.cutPrefix + name)
        let bars = SystemBars(app)
        var findings: [String] = []
        do {
            try app.performAccessibilityAudit(for: AccessibilityAudit.auditedTypes) { issue in
                if !AccessibilityAudit.isExempt(issue, in: bars) { findings.append(AuditFinding(issue).message + "\n") }
                return true
            }
        } catch {
            findings.append("The audit couldn't run: \(error)")
        }
        keep(XCTAttachment(string: findings.joined()), named: Tour.auditPrefix + name)
    }

    func keep(_ attachment: XCTAttachment, named name: String? = nil) {
        if let name { attachment.name = name }
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

extension ScreenTourUITests {
    /// Scrolls Activity back to its top, past the bar over it, and opens everything friends are watching.
    @MainActor
    private func openWatchingNow(_ app: XCUIApplication) {
        let seeAll = app.buttons[AccessibilityID.Activity.seeAllWatching]
        app.scroll(to: seeAll, up: false, limit: UITimeout.longPageSwipes)
        app.swipeDown(velocity: .slow)
        seeAll.tap()
        XCTAssertTrue(app.navigationBars["Watching Now"].appears())
    }

    /// Turns a full-screen page with a long drag, which works on an iPad's taller screen too, where a quick swipe falls short.
    @MainActor
    func turnPage(_ app: XCUIApplication) {
        let window = app.windows.firstMatch
        window.coordinate(withNormalizedOffset: Tour.dragStart)
            .press(forDuration: Tour.dragPressSeconds, thenDragTo: window.coordinate(withNormalizedOffset: Tour.dragEnd))
    }

    @MainActor
    func back(_ app: XCUIApplication) {
        app.backButton.tap()
    }

    /// Home, then a tile opening its show on the next episode.
    @MainActor
    private func captureContinueWatching(_ app: XCUIApplication) {
        capture(app, "12-home")
        app.buttons[AccessibilityID.Home.card(ShowID.bear)].tap()
        let nextEpisode = app.buttons[AccessibilityID.ShowDetail.episode(season: 1, number: 4)]
        XCTAssertTrue(nextEpisode.waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))
        capture(app, "12b-show-on-next-episode")
        app.scroll(to: app.buttons[AccessibilityID.ShowDetail.nextUp], up: false, limit: UITimeout.longPageSwipes)
        capture(app, "12c-show-next-episode-card")
        back(app)
    }
}
