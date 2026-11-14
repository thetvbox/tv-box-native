import XCTest

enum UITimeout {
    static let element: TimeInterval = 10
    static let navigation: TimeInterval = 5
    static let swipes = 12
    /// Long enough for the context menu to open even when the simulator is busy, so the press never lands as a tap.
    static let longPress: TimeInterval = 2
    /// The longest an audit waits for the screen to stop moving; a screen that animates for good is audited after it.
    static let stillness: TimeInterval = 3
    /// How often a wait looks again; XCTest's own waits look again only after a whole second, which adds up across the suite.
    static let poll: TimeInterval = 0.1
}

enum UIWait {
    /// Checks `condition` at once and then every `UITimeout.poll` until it holds or `timeout` passes.
    @MainActor
    static func until(_ timeout: TimeInterval, _ condition: () -> Bool) -> Bool {
        let deadline = Date.now.addingTimeInterval(timeout)
        while !condition() {
            guard Date.now < deadline else { return false }
            RunLoop.current.run(until: Date.now.addingTimeInterval(UITimeout.poll))
        }
        return true
    }
}

enum UILaunch {
    enum Scenario {
        static let signedOut = "signedOut"
        static let needsAccount = "needsAccount"
        static let onboarding = "onboarding"
        static let ready = "ready"
        static let watching = "watching"
        static let locked = "locked"
    }

    static let sampleName = "Tarun"
    static let sampleShow = "Severance"

    static let offlineArgument = "-uitest"
    static let scenarioArgument = "-uitest-scenario"
    static let languageArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
    static let darkModeMarker = "-uitest-dark-appearance"
    static let liveActivityArgument = "-uitest-live-activity"
    static let validCode = "123456"
    static let wrongCode = "000000"
    static let inviteCode = "tvbox-invite"

    static let darkModeArguments = [darkModeMarker]
    static let largestTextArguments = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
    /// Launches as if the device last saw an older release's What's New.
    static let updatedArguments = ["-tvbox.whatsNewSeen", "0.9"]

    @MainActor
    static func app(scenario: String, extraArguments: [String] = []) -> XCUIApplication {
        XCUIDevice.shared.appearance = extraArguments.contains(darkModeMarker) ? .dark : .light
        let app = XCUIApplication()
        app.launchArguments = [offlineArgument, scenarioArgument, scenario] + languageArguments + extraArguments
        app.launch()
        return app
    }

    /// Launches into the signed-in app and opens the Profile tab, waiting for its header.
    @MainActor
    static func profile(scenario: String, extraArguments: [String] = []) -> XCUIApplication {
        let app = app(scenario: scenario, extraArguments: extraArguments)
        app.waitForHome()
        app.openTab("Profile")
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.followers].appears(timeout: UITimeout.element))
        return app
    }

    /// Opens Ada's profile from Members, in the `watching` scenario where she follows you.
    @MainActor
    static func adasProfile(extraArguments: [String] = []) -> XCUIApplication {
        let app = profile(scenario: Scenario.watching, extraArguments: extraArguments)
        app.buttons[AccessibilityID.Profile.members].tap()
        app.element(containing: "Ada Lovelace").tapWhenReady()
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.MemberProfile.screen].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.compare].appears(timeout: UITimeout.element))
        return app
    }

    /// Launches into the signed-in app and opens the Activity tab, waiting for its Following and Everyone control.
    @MainActor
    static func activity(scenario: String, extraArguments: [String] = []) -> XCUIApplication {
        let app = app(scenario: scenario, extraArguments: extraArguments)
        app.waitForHome()
        app.openTab("Activity")
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Activity.scope].appears(timeout: UITimeout.element))
        return app
    }
}

extension XCUIApplication {
    /// The Home tab's title greeting a person by name for the time of day; at the largest text sizes it leaves the name out.
    @MainActor
    func homeTitle(for name: String) -> XCUIElement {
        navigationBars.matching(NSPredicate(format: "identifier CONTAINS %@", ", \(name)")).firstMatch
    }

    /// The Home tab's page, whatever its title says.
    @MainActor
    var homeScreen: XCUIElement {
        scrollViews[AccessibilityID.Home.screen]
    }

    /// Waits until Home is showing, greeting the person by name when one is given, and the app lock is out of the way.
    @MainActor
    func waitForHome(of name: String? = nil) {
        XCTAssertTrue(homeScreen.appears(timeout: UITimeout.element))
        if let name { XCTAssertTrue(homeTitle(for: name).appears(timeout: UITimeout.element)) }
        XCTAssertTrue(staticTexts[AccessibilityID.Lock.title].disappears(timeout: UITimeout.element))
    }

    /// Waits until the lock screen is up and has hidden Home from VoiceOver.
    @MainActor
    func waitForLockScreen() {
        XCTAssertTrue(buttons[AccessibilityID.Lock.unlock].appears(timeout: UITimeout.element))
        XCTAssertTrue(homeScreen.disappears(timeout: UITimeout.navigation))
    }

    /// The first element whose label contains the text, however the view groups it for VoiceOver.
    @MainActor
    func element(containing text: String) -> XCUIElement {
        descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// The first element whose label contains the text in any letter case, for section headers the system may capitalize.
    @MainActor
    func element(mentioning text: String) -> XCUIElement {
        descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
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

    /// Opens Search and waits for this week's trending shows.
    @MainActor
    func openSearch() {
        openTab("Search")
        XCTAssertTrue(otherElements[AccessibilityID.Search.trending].appears(timeout: UITimeout.element))
    }

    /// The search field of the Search tab; tapping the selected tab again brings it up if the tab bar hasn't yet.
    @MainActor
    func searchField() -> XCUIElement {
        let field = searchFields.firstMatch
        if !field.appears(timeout: UITimeout.navigation) { tabBars.buttons["Search"].tap() }
        XCTAssertTrue(field.appears(timeout: UITimeout.navigation), "No search field: \(debugDescription)")
        return field
    }

    /// Opens a trending show from Search and waits for its page to load.
    @MainActor
    func openShow(_ name: String = UILaunch.sampleShow) {
        openSearch()
        element(containing: name).tapWhenReady()
        let share = buttons[AccessibilityID.ShowDetail.share]
        XCTAssertTrue(share.waits(for: \.isHittable, toBe: true, timeout: UITimeout.element), "The zoom into the show never settled")
        XCTAssertTrue(buttons[AccessibilityID.ShowDetail.lists].appears(timeout: UITimeout.element))
    }

    /// Swipes the screen up, or down to go back toward the top, until the element is on screen.
    @MainActor
    func scroll(to element: XCUIElement, up: Bool = true) {
        var swipes = 0
        while !(element.exists && element.isHittable), swipes < UITimeout.swipes {
            if up { swipeUp(velocity: .slow) } else { swipeDown(velocity: .slow) }
            swipes += 1
        }
        XCTAssertTrue(element.isHittable, "\(element) never scrolled into view")
    }

    /// Swipes up until the element exists, for one that can't be tapped, such as an episode that hasn't aired.
    @MainActor
    func scroll(toExisting element: XCUIElement) {
        var swipes = 0
        while !element.exists, swipes < UITimeout.swipes {
            swipeUp(velocity: .slow)
            swipes += 1
        }
        XCTAssertTrue(element.exists, "\(element) never appeared")
    }

    /// Opens Settings from the gear on the Profile tab.
    @MainActor
    func openSettings() {
        openTab("Profile")
        buttons[AccessibilityID.Profile.settings].tapWhenReady()
        XCTAssertTrue(navigationBars["Settings"].appears(timeout: UITimeout.navigation))
    }
}

extension XCUIElement {
    /// Waits for the element to exist, looking again every tenth of a second.
    @MainActor
    func appears(timeout: TimeInterval = UITimeout.element) -> Bool {
        UIWait.until(timeout) { exists }
    }

    /// Waits for the element to go away, looking again every tenth of a second.
    @MainActor
    func disappears(timeout: TimeInterval = UITimeout.element) -> Bool {
        UIWait.until(timeout) { !exists }
    }

    /// Waits until one of the element's properties reads `value`.
    @MainActor
    func waits<Value: Equatable>(for property: KeyPath<XCUIElement, Value>, toBe value: Value, timeout: TimeInterval) -> Bool {
        UIWait.until(timeout) { exists && self[keyPath: property] == value }
    }

    /// Waits for the element to exist, then taps it.
    @MainActor
    func tapWhenReady() {
        XCTAssertTrue(appears())
        tap()
    }

    /// Waits until VoiceOver would read the element's value as `value`.
    @MainActor
    func waitForValue(_ value: String, timeout: TimeInterval = UITimeout.element) -> Bool {
        UIWait.until(timeout) { exists && self.value as? String == value }
    }

    /// Waits until two screenshots in a row match, so a check sees the screen after its animations rather than during them.
    @MainActor
    func waitForStillness(timeout: TimeInterval = UITimeout.stillness) {
        let deadline = Date.now.addingTimeInterval(timeout)
        var previous = screenshot().pngRepresentation
        while Date.now < deadline {
            let current = screenshot().pngRepresentation
            if current == previous { return }
            previous = current
        }
    }

    /// Waits until VoiceOver's label for the element contains `text`.
    @MainActor
    func waitForLabel(containing text: String, timeout: TimeInterval = UITimeout.element) -> Bool {
        UIWait.until(timeout) { exists && label.contains(text) }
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
