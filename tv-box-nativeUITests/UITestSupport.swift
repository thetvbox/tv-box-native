import XCTest

enum UITimeout {
    static let element: TimeInterval = 10
    static let navigation: TimeInterval = 5
}

enum UILaunch {
    enum Scenario {
        static let signedOut = "signedOut"
        static let needsAccount = "needsAccount"
        static let onboarding = "onboarding"
        static let ready = "ready"
        static let locked = "locked"
    }

    static let sampleName = "Tarun"

    static let offlineArgument = "-uitest"
    static let scenarioArgument = "-uitest-scenario"
    static let languageArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
    static let darkModeMarker = "-uitest-dark-appearance"
    static let validCode = "123456"
    static let wrongCode = "000000"
    static let inviteCode = "tvbox-invite"

    static let darkModeArguments = [darkModeMarker]
    static let largestTextArguments = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    @MainActor
    static func app(scenario: String, extraArguments: [String] = []) -> XCUIApplication {
        XCUIDevice.shared.appearance = extraArguments.contains(darkModeMarker) ? .dark : .light
        let app = XCUIApplication()
        let appArguments = extraArguments.filter { $0 != darkModeMarker }
        app.launchArguments = [offlineArgument, scenarioArgument, scenario] + languageArguments + appArguments
        app.launch()
        return app
    }
}

extension XCUIApplication {
    /// The Home tab's title for a signed-in person.
    @MainActor
    func homeTitle(for name: String = UILaunch.sampleName) -> XCUIElement {
        navigationBars["Welcome, \(name)"]
    }

    /// Waits until Home is showing for the person and the app lock is out of the way.
    @MainActor
    func waitForHome(of name: String = UILaunch.sampleName) {
        XCTAssertTrue(homeTitle(for: name).waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(staticTexts[AccessibilityID.Lock.title].waitForNonExistence(timeout: UITimeout.element))
    }

    /// Waits until the lock screen is up and has hidden Home from VoiceOver.
    @MainActor
    func waitForLockScreen() {
        XCTAssertTrue(buttons[AccessibilityID.Lock.unlock].waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(homeTitle().waitForNonExistence(timeout: UITimeout.navigation))
    }

    /// The first element whose label contains the text, however the view groups it for VoiceOver.
    @MainActor
    func element(containing text: String) -> XCUIElement {
        descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// The notifications bell once its label matches, since the unseen count arrives a moment after Home appears.
    @MainActor
    func bell(labelled format: String, _ text: String) -> XCUIElement {
        let matchesLabel = NSPredicate(format: format, text)
        return buttons.matching(identifier: AccessibilityID.Notifications.bell).matching(matchesLabel).firstMatch
    }

    /// Opens one of the tab bar's sections.
    @MainActor
    func openTab(_ title: String) {
        tabBars.buttons[title].tapWhenReady()
    }

    /// Opens Settings from the gear on the Profile tab.
    @MainActor
    func openSettings() {
        openTab("Profile")
        buttons[AccessibilityID.Profile.settings].tapWhenReady()
        XCTAssertTrue(navigationBars["Settings"].waitForExistence(timeout: UITimeout.navigation))
    }
}

extension XCUIElement {
    /// Waits for the element to exist, then taps it.
    @MainActor
    func tapWhenReady() {
        XCTAssertTrue(waitForExistence(timeout: UITimeout.element))
        tap()
    }

    /// Waits for the element, then types into it.
    @MainActor
    func tapAndType(_ text: String) {
        tapWhenReady()
        typeText(text)
    }

    /// Replaces the field's current text with `text`.
    @MainActor
    func clearAndTypeText(_ text: String) {
        guard let current = value as? String else { return }
        tap()
        typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        typeText(text)
    }
}
