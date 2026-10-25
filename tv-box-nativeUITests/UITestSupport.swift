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
    }

    static let offlineArgument = "-uitest"
    static let scenarioArgument = "-uitest-scenario"
    static let languageArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
    static let validCode = "123456"
    static let wrongCode = "000000"

    @MainActor
    static func app(scenario: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [offlineArgument, scenarioArgument, scenario] + languageArguments
        app.launch()
        return app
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
