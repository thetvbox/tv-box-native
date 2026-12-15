import XCTest

enum UITimeout {
    static let element: TimeInterval = 10
    static let navigation: TimeInterval = 5
    static let swipes = 12
    static let longPageSwipes = 30
    static let tabBarSwipes = 3
    /// Enough to reach the end of a feed narrowed to one person.
    static let shortFeedSwipes = 3
    static let retries = 4
    static let longPress: TimeInterval = 1
    static let stillness: TimeInterval = 3
    static let poll: TimeInterval = 0.1
    /// How long a test that may hang in the simulator's accessibility audit gets before it gives up and retries.
    static let stuckAudit: TimeInterval = 60
}

enum UIWait {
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

    static let sampleName = "Jordan"
    static let sampleShow = "Severance"

    static let offlineArgument = "-uitest"
    static let scenarioArgument = "-uitest-scenario"
    static let languageArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
    static let darkModeMarker = "-uitest-dark-appearance"
    static let liveActivityArgument = "-uitest-live-activity"
    static let localPushArgument = "-uitest-local-push"
    static let airingArgument = "-uitest-airing"
    static let liveCatalogArgument = "-uitest-live-catalog"
    static let recapArgument = "-uitest-recap"
    /// Gives Ada ten thousand episodes over two hundred shows, as big a library as the group's busiest member's.
    static let heavyArgument = "-uitest-heavy"
    static let hideSpoilersArgument = "-uitest-hide-spoilers"
    static let noPasscodeArgument = "-uitest-no-passcode"
    static let ageCheckArgument = "-uitest-age-check"
    static let minorArgument = "-uitest-minor"
    static let failArgument = "-uitest-fail"
    static let passArgument = "-uitest-pass"
    static let slowArgument = "-uitest-slow"
    /// Keeps backgrounds and placeholders moving, which UI tests otherwise hold still for steady screenshots.
    static let motionArgument = "-uitest-motion"
    static let goneArgument = "-uitest-gone"
    static let validCode = "123456"
    static let wrongCode = "000000"

    static let darkModeArguments = [darkModeMarker]
    static let largestTextArguments = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
    static let updatedArguments = ["-tvbox.whatsNewSeen", "0.9"]

    @MainActor
    static func app(scenario: String, extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        let appearance: XCUIDevice.Appearance = extraArguments.contains(darkModeMarker) ? .dark : .light
        if XCUIDevice.shared.appearance != appearance {
            // Changing it waits for the last test's app to settle, a full minute when that app was left mid-animation.
            app.terminate()
            XCUIDevice.shared.appearance = appearance
        }
        app.launchArguments = [offlineArgument, scenarioArgument, scenario] + languageArguments + extraArguments
        app.launch()
        return app
    }

    @MainActor
    static func failing(_ calls: String..., times: Int = 1) -> XCUIApplication {
        failing(calls, times: times)
    }

    /// Arguments that let `call` through `passes` times and then fail it once, so a loaded screen fails to refresh.
    static func failArguments(_ call: String, after passes: Int) -> [String] {
        Array(repeating: [passArgument, call], count: passes).flatMap(\.self) + [failArgument, call]
    }

    @MainActor
    static func failing(_ calls: [String], times: Int = 1) -> XCUIApplication {
        let repeated = calls.flatMap { Array(repeating: [failArgument, $0], count: times) }
        return app(scenario: Scenario.watching, extraArguments: repeated.flatMap(\.self))
    }

    @MainActor
    static func profile(scenario: String, extraArguments: [String] = []) -> XCUIApplication {
        let app = app(scenario: scenario, extraArguments: extraArguments)
        app.waitForHome()
        app.openTab("Profile")
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.followers].appears(timeout: UITimeout.element))
        return app
    }

    @MainActor
    static func adasProfile(extraArguments: [String] = []) -> XCUIApplication {
        let app = profile(scenario: Scenario.watching, extraArguments: extraArguments)
        app.buttons[AccessibilityID.Profile.members].tap()
        app.element(containing: "Ada Lovelace").tapWhenReady()
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.MemberProfile.screen].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.compare].appears(timeout: UITimeout.element))
        return app
    }

    @MainActor
    static func recap(extraArguments: [String] = []) -> XCUIApplication {
        let app = profile(scenario: Scenario.watching, extraArguments: [recapArgument] + extraArguments)
        app.buttons[AccessibilityID.Recap.open].tapWhenReady()
        XCTAssertTrue(app.recapPage("opening").appears(timeout: UITimeout.element))
        return app
    }

    @MainActor
    static func activity(scenario: String, extraArguments: [String] = []) -> XCUIApplication {
        let app = app(scenario: scenario, extraArguments: extraArguments)
        app.waitForHome()
        app.openTab("Activity")
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Activity.scope].appears(timeout: UITimeout.element))
        return app
    }
}

enum RecapSeed {
    static let latestDaysAgo = 1.0
    static let rewatchDaysAgo = 400.0
    static let secondsPerDay = 86_400.0

    static var latestYear: String { year(daysAgo: latestDaysAgo) }
    static var rewatchYear: String { year(daysAgo: rewatchDaysAgo) }

    private static func year(daysAgo: Double) -> String {
        String(Calendar.current.component(.year, from: Date.now.addingTimeInterval(-daysAgo * secondsPerDay)))
    }
}

extension XCUIApplication {
    @MainActor
    func homeTitle(for name: String) -> XCUIElement {
        navigationBars.matching(NSPredicate(format: "identifier CONTAINS %@", ", \(name)")).firstMatch
    }

    @MainActor
    var homeScreen: XCUIElement {
        scrollViews[AccessibilityID.Home.screen]
    }

    @MainActor
    func waitForHome(of name: String? = nil) {
        XCTAssertTrue(homeScreen.appears(timeout: UITimeout.element))
        if let name { XCTAssertTrue(homeTitle(for: name).appears(timeout: UITimeout.element)) }
        XCTAssertTrue(staticTexts[AccessibilityID.Lock.title].disappears(timeout: UITimeout.element))
    }

    @MainActor
    func waitForLockScreen() {
        XCTAssertTrue(buttons[AccessibilityID.Lock.unlock].appears(timeout: UITimeout.element))
        XCTAssertTrue(homeScreen.disappears(timeout: UITimeout.navigation))
    }

    @MainActor
    func recapPage(_ chapter: String) -> XCUIElement {
        descendants(matching: .any)[AccessibilityID.Recap.page(chapter)]
    }

    @MainActor
    func element(containing text: String) -> XCUIElement {
        descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    @MainActor
    func element(mentioning text: String) -> XCUIElement {
        descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    @MainActor
    func bell(labelled format: String, _ text: String) -> XCUIElement {
        let matchesLabel = NSPredicate(format: format, text)
        return buttons.matching(identifier: AccessibilityID.Notifications.bell).matching(matchesLabel).firstMatch
    }

    /// The navigation bar's own overflow button, which holds a page's rarer actions.
    var overflowMenuButton: XCUIElement {
        buttons[UITestLabel.overflowMenu].firstMatch
    }

    /// Opens the system's overflow menu and picks an item by name, since the menu shows its items without their identifiers.
    @MainActor
    func chooseFromOverflowMenu(_ item: String) {
        overflowMenuButton.tapWhenReady()
        collectionViews.buttons[item].tapWhenReady()
    }

    @MainActor
    func openTab(_ title: String) {
        // An iPad shows its tabs along the top and iPhone Duo down the side, as plain buttons rather than a tab bar.
        let bar = tabBars.firstMatch
        let tab = bar.exists ? bar.buttons[title] : buttons[title].firstMatch
        // Search folds the other tabs into one button that brings them back; scrolling down shrinks the bar until scrolled up.
        var swipes = 0
        while !tab.waitForExistence(timeout: UITimeout.stillness), swipes < UITimeout.tabBarSwipes {
            let folded = bar.exists && bar.buttons.count == 1 && searchFields.firstMatch.exists
            if folded { bar.buttons.firstMatch.tap() } else { swipeDown(velocity: .fast) }
            swipes += 1
        }
        tab.tapWhenReady()
        // iOS 26 turns the Search tab into its search field once picked, so a tab that's gone has opened.
        if tab.exists, !tab.waits(for: \.isSelected, toBe: true, timeout: UITimeout.navigation), tab.exists { tab.tap() }
    }

    @MainActor
    func openSearch() {
        openTab("Search")
        // Placeholders hold the Top 10's place first, so wait for its posters.
        let top = descendants(matching: .any)[AccessibilityID.Search.topChart].firstMatch
        XCTAssertTrue(top.buttons.firstMatch.appears(timeout: UITimeout.element))
    }

    @MainActor
    func searchField() -> XCUIElement {
        let field = searchFields.firstMatch
        if !field.appears(timeout: UITimeout.navigation) { tabBars.buttons["Search"].tap() }
        XCTAssertTrue(field.appears(timeout: UITimeout.navigation), "No search field: \(debugDescription)")
        return field
    }

    @MainActor
    func openShow(_ name: String = UILaunch.sampleShow) {
        openSearch()
        element(containing: name).tapWhenReady()
        let share = buttons[AccessibilityID.ShowDetail.share]
        XCTAssertTrue(share.waits(for: \.isHittable, toBe: true, timeout: UITimeout.element), "The zoom into the show never settled")
        XCTAssertTrue(buttons[AccessibilityID.ShowDetail.lists].appears(timeout: UITimeout.element))
    }

    @MainActor
    func scroll(to element: XCUIElement, up: Bool = true, limit: Int = UITimeout.swipes) {
        var swipes = 0
        // An element not found ahead may have been scrolled past, so the search then heads back the other way.
        while !isUncovered(element), swipes < limit * 2 {
            if (swipes < limit) == up { swipeUp(velocity: .slow) } else { swipeDown(velocity: .slow) }
            swipes += 1
        }
        XCTAssertTrue(element.isHittable, "\(element) never scrolled into view")
    }

    @MainActor
    func isUncovered(_ element: XCUIElement) -> Bool {
        guard element.exists, element.isHittable || element.elementType == .other else { return false }
        let bars = SystemBars(self)
        let barTop = bars.tab.isEmpty ? bars.screen.maxY : bars.tab.minY
        // A missing toast's snapshot retries for seconds, so check it exists; a snapshot then, since the toast can leave mid-check.
        let toast = otherElements[AccessibilityID.Undo.toast]
        let toastTop = toast.exists ? (try? toast.snapshot())?.frame.minY ?? barTop : barTop
        // Judged by its middle, where a tap lands, since content runs on under iOS 26's floating bar.
        return element.frame.midY <= min(barTop, toastTop)
    }

    @MainActor
    func openHomeList(_ name: String) {
        let lists = descendants(matching: .any)[AccessibilityID.Home.lists].firstMatch
        scroll(toExisting: lists)
        let list = lists.buttons.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
        scroll(to: list)
        list.tap()
    }

    @MainActor
    func openProfileList(_ name: String) {
        showSection("Lists")
        let list = buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        scroll(to: list)
        list.tap()
    }

    /// Opens a part of the profile's library, such as "Finished", on its own page.
    @MainActor
    func showSection(_ title: String, up: Bool = true) {
        let row = buttons[AccessibilityID.Profile.library(title.lowercased())]
        scroll(to: row, up: up)
        // A row left under the bar at the top takes the bar's tap, so bring it down clear of it first.
        if row.frame.minY < navigationBars.firstMatch.frame.maxY { swipeDown(velocity: .slow) }
        row.tap()
        XCTAssertTrue(navigationBars[title].appears(timeout: UITimeout.navigation))
    }

    /// Drags the screen's content down from near the top, as a finger pulls a list to refresh it.
    @MainActor
    func pullToRefresh() {
        let start = coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        start.press(forDuration: UITimeout.poll, thenDragTo: coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)))
    }

    @MainActor
    func scroll(toExisting element: XCUIElement) {
        var swipes = 0
        while !element.exists, swipes < UITimeout.swipes {
            swipeUp(velocity: .slow)
            swipes += 1
        }
        XCTAssertTrue(element.exists, "\(element) never appeared")
    }

    @MainActor
    func openSettings() {
        openTab("Profile")
        buttons[AccessibilityID.Profile.settings].tapWhenReady()
        XCTAssertTrue(navigationBars["Settings"].appears(timeout: UITimeout.navigation))
    }
}

extension XCUIElement {
    @MainActor
    func appears(timeout: TimeInterval = UITimeout.element) -> Bool {
        UIWait.until(timeout) { exists }
    }

    @MainActor
    func disappears(timeout: TimeInterval = UITimeout.element) -> Bool {
        UIWait.until(timeout) { !exists }
    }

    @MainActor
    func waits<Value: Equatable>(for property: KeyPath<XCUIElement, Value>, toBe value: Value, timeout: TimeInterval) -> Bool {
        UIWait.until(timeout) { exists && self[keyPath: property] == value }
    }

    @MainActor
    func tapWhenReady() {
        XCTAssertTrue(appears())
        tap()
    }

    @MainActor
    func waitForValue(_ value: String, timeout: TimeInterval = UITimeout.element) -> Bool {
        UIWait.until(timeout) { exists && self.value as? String == value }
    }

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

    @MainActor
    func waitForLabel(containing text: String, timeout: TimeInterval = UITimeout.element) -> Bool {
        UIWait.until(timeout) { exists && label.contains(text) }
    }

    @MainActor
    func tapAndType(_ text: String) {
        tapWhenReady()
        typeText(text)
    }

    @MainActor
    func clearAndTypeText(_ text: String) {
        guard let current = value as? String else { return }
        tap()
        typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        typeText(text)
    }
}

extension XCUIApplication {
    @MainActor
    func retry(_ identifier: String) {
        let button = buttons[identifier]
        XCTAssertTrue(button.appears(timeout: UITimeout.element), "No \(identifier) button: \(debugDescription)")
        var taps = 0
        while button.exists, taps < UITimeout.retries {
            button.tap()
            taps += 1
            _ = button.disappears(timeout: UITimeout.navigation)
            _ = button.appears(timeout: UITimeout.stillness)
        }
        XCTAssertFalse(button.exists, "\(identifier) is still showing after \(taps) retries")
    }
}
