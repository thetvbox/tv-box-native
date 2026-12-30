import XCTest

extension UILaunch {
    /// Add Friends, which Profile opens, with nothing typed yet.
    @MainActor
    static func findPeople(extraArguments: [String] = []) -> XCUIApplication {
        let app = app(scenario: Scenario.watching, extraArguments: extraArguments)
        app.waitForHome()
        app.openAddFriends()
        return app
    }

    @MainActor
    static func adasProfile(extraArguments: [String] = []) -> XCUIApplication {
        let app = app(scenario: Scenario.watching, extraArguments: extraArguments)
        app.waitForHome()
        app.openAddFriends()
        app.buttons[AccessibilityID.Members.row("ada")].tapWhenReady()
        XCTAssertTrue(app.anyElement(AccessibilityID.MemberProfile.screen).appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.compare].appears(timeout: UITimeout.element))
        return app
    }
}

extension XCUIApplication {
    /// Add Friends, from the button on Profile.
    @MainActor
    func openAddFriends() {
        openTab("Profile")
        buttons[AccessibilityID.Profile.addFriends].tapWhenReady()
        XCTAssertTrue(anyElement(AccessibilityID.Members.screen).appears(timeout: UITimeout.element))
    }

    /// Types into Add Friends' search field and waits for that person's row.
    @MainActor
    func findPerson(_ username: String) {
        let field = searchFields.firstMatch
        field.tapWhenReady()
        field.typeText(username)
        XCTAssertTrue(buttons[AccessibilityID.Members.row(username)].appears(timeout: UITimeout.element))
    }

    /// Settings' page of who sees what you watch.
    @MainActor
    func openSharingSettings() {
        openSettings()
        let sharing = buttons[AccessibilityID.Settings.sharing]
        scroll(to: sharing)
        sharing.tap()
    }
}
