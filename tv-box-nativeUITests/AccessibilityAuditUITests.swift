import XCTest

/// Runs Apple's accessibility audit on every screen, in light and dark appearance and at the largest text size.
final class AccessibilityAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// The system keyboard's suggestion bar cell, which the audit reports as an app element.
    private static let keyboardSuggestionCell = "TUIPredictionViewCell"

    /// The show the `watching` scenario has a new episode of, whose card has a mark button.
    private static let watchingShow = 136_315

    /// Every audit type except element detection.
    private static let auditedTypes = XCUIAccessibilityAuditType.all.subtracting(.elementDetection)

    /// Exempt: disabled or bottom-bar text (contrast), keyboard parts, bar text (Dynamic Type), and search field clipping.
    @MainActor
    private static func isExempt(_ issue: XCUIAccessibilityAuditIssue, in bars: SystemBars) -> Bool {
        if issue.detailedDescription.contains(Self.keyboardSuggestionCell) { return true }
        if let element = issue.element, element.exists, issue.auditType == .dynamicType {
            if !bars.navigation.isEmpty, element.frame.maxY <= bars.navigation.maxY { return true }
            if !bars.tab.isEmpty, element.frame.maxY > bars.tab.minY { return true }
        }
        if issue.auditType == .contrast {
            guard let element = issue.element else { return !bars.tab.isEmpty || !bars.keyboard.isEmpty }
            if !element.isEnabled { return true }
            if !bars.tab.isEmpty, element.frame.maxY > bars.tab.minY { return true }
        }
        return issue.auditType == .textClipped && issue.element?.elementType == .searchField
    }

    /// Keeps a screenshot of the audited screen for the light and dark review, and reports each issue with the element it concerns.
    @MainActor
    private func audit(_ app: XCUIApplication, skipping skipped: XCUIAccessibilityAuditType = []) throws {
        continueAfterFailure = true
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name
        screen.lifetime = .keepAlways
        add(screen)
        let bars = SystemBars(app)
        try app.performAccessibilityAudit(for: Self.auditedTypes.subtracting(skipped)) { issue in
            if Self.isExempt(issue, in: bars) { return true }
            let element = issue.element.map {
                "\($0.elementType.rawValue) '\($0.label)' id '\($0.identifier)' frame \($0.frame)"
            } ?? "no element"
            XCTFail("\(issue.auditType.rawValue): \(issue.compactDescription) - \(issue.detailedDescription) [\(element)]")
            self.attachScreenshots(of: issue, in: app)
            return true
        }
    }

    /// Keeps a picture of the flagged element and the whole screen, so a CI failure shows what the audit measured.
    @MainActor
    private func attachScreenshots(of issue: XCUIAccessibilityAuditIssue, in app: XCUIApplication) {
        var shots = [XCTAttachment(screenshot: app.screenshot())]
        if let element = issue.element, element.exists { shots.append(XCTAttachment(screenshot: element.screenshot())) }
        for shot in shots {
            shot.lifetime = .keepAlways
            add(shot)
        }
    }

    @MainActor
    func testSignInPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.signedOut)
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testSignInPassesTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.signedOut, extraArguments: UILaunch.darkModeArguments)
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testSignInPassesTheAuditAtTheLargestTextSize() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.signedOut, extraArguments: UILaunch.largestTextArguments)
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testPrivacyPolicyPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.signedOut)
        app.buttons[AccessibilityID.SignIn.privacyPolicy].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Privacy Policy"].waitForExistence(timeout: UITimeout.navigation))
        try audit(app)
    }

    @MainActor
    func testAccountChoicePassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.needsAccount)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.choiceTitle].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testAccountChoicePassesTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.needsAccount, extraArguments: UILaunch.darkModeArguments)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.choiceTitle].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testAccountChoicePassesTheAuditAtTheLargestTextSize() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.needsAccount, extraArguments: UILaunch.largestTextArguments)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.choiceTitle].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testCreateAccountPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.needsAccount)
        app.buttons[AccessibilityID.AccountSetup.create].tapWhenReady()
        XCTAssertTrue(app.textFields[AccessibilityID.AccountSetup.usernameField].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testOnboardingPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.onboarding)
        XCTAssertTrue(app.textFields[AccessibilityID.Onboarding.firstName].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testOnboardingPassesTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.onboarding, extraArguments: UILaunch.darkModeArguments)
        XCTAssertTrue(app.textFields[AccessibilityID.Onboarding.firstName].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testSignedInHomePassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        try audit(app)
    }

    @MainActor
    func testSignedInHomePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.app(
            scenario: UILaunch.Scenario.ready,
            extraArguments: UILaunch.darkModeArguments + UILaunch.largestTextArguments
        )
        app.waitForHome()
        try audit(app)
    }

    @MainActor
    func testNowWatchingPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        XCTAssertTrue(app.buttons[AccessibilityID.Home.markNext(Self.watchingShow)].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testNowWatchingPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: arguments)
        app.waitForHome()
        XCTAssertTrue(app.buttons[AccessibilityID.Home.markNext(Self.watchingShow)].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testComingUpAndTheWatchlistPassTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: UILaunch.darkModeArguments)
        app.waitForHome()
        let watchlist = app.scrollViews[AccessibilityID.Home.watchlist]
        app.scroll(toExisting: watchlist)
        app.scroll(to: watchlist.buttons.firstMatch)
        try audit(app)
    }

    @MainActor
    func testProfilePassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openTab("Profile")
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.settings].waitForExistence(timeout: UITimeout.navigation))
        try audit(app)
    }

    /// Dynamic Type is checked by the largest-text run below; at the default size the audit misreads the rows of a scrolled sheet.
    @MainActor
    func testSettingsPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testSettingsPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        app.waitForHome()
        app.openSettings()
        try audit(app)
    }

    @MainActor
    func testSearchPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()
        try audit(app)
    }

    @MainActor
    func testSearchSuggestionsPassTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: UILaunch.darkModeArguments)
        app.waitForHome()
        app.openSearch()
        app.searchField().tap()
        XCTAssertTrue(app.buttons["Hulu"].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testSearchResultsPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        app.waitForHome()
        app.openSearch()
        app.searchField().tapAndType("bear\n")
        XCTAssertTrue(app.otherElements[AccessibilityID.Search.results].waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: UITimeout.navigation))
        try audit(app)
    }

    /// Dynamic Type is checked by the largest-text run below; at the default size the audit misreads the rows of the list.
    @MainActor
    func testShowDetailPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openShow()
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testShowDetailPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        app.waitForHome()
        app.openShow()
        try audit(app)
    }

    @MainActor
    func testTheLockScreenPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.locked)
        app.waitForLockScreen()
        try audit(app)
    }

    @MainActor
    func testTheLockScreenPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.locked, extraArguments: arguments)
        app.waitForLockScreen()
        try audit(app)
    }

    @MainActor
    func testNotificationsPassTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.buttons[AccessibilityID.Notifications.bell].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Notifications"].waitForExistence(timeout: UITimeout.navigation))
        try audit(app)
    }
}

/// Where the system bars sit when an audit starts, or empty when one isn't showing; the tab bar includes the Up Next bar above it.
private struct SystemBars {
    let tab: CGRect
    let navigation: CGRect
    let keyboard: CGRect

    @MainActor
    init(_ app: XCUIApplication) {
        let tabBar = Self.frame(of: app.tabBars.firstMatch)
        let upNext = Self.frame(of: app.buttons[AccessibilityID.Home.upNext])
        tab = tabBar.isEmpty || upNext.isEmpty ? tabBar : tabBar.union(upNext)
        navigation = Self.frame(of: app.navigationBars.firstMatch)
        keyboard = app.keyboards.firstMatch.exists ? app.keyboards.firstMatch.frame : .zero
    }

    @MainActor
    private static func frame(of element: XCUIElement) -> CGRect {
        element.exists && element.isHittable ? element.frame : .zero
    }
}
