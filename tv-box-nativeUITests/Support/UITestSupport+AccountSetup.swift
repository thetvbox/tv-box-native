import XCTest

extension XCUIApplication {
    /// Answers the new-account form: a free username, a name, and an adult's birthday from the calendar, leaving Create to tap.
    @MainActor
    func fillInNewAccount(username: String) {
        textFields[AccessibilityID.AccountSetup.usernameField].tapAndType(username)
        XCTAssertTrue(staticTexts[AccessibilityID.AccountSetup.usernameAvailable].appears(timeout: UITimeout.element))
        textFields[AccessibilityID.AccountSetup.firstName].tapAndType("Ada")
        // Return twice, through the optional display name, puts the keyboard away so it can't cover the birthday on a small phone.
        textFields[AccessibilityID.AccountSetup.lastName].tapAndType("Lovelace\n")
        typeText("\n")
        XCTAssertTrue(keyboards.firstMatch.disappears(timeout: UITimeout.element))
        let birthday = datePickers[AccessibilityID.AccountSetup.birthdayPicker]
        scroll(to: birthday)
        birthday.tap()
        // The calendar opens on a month twenty years back, so its first day already makes an adult.
        let calendar = datePickers.matching(NSPredicate(format: "identifier != %@", AccessibilityID.AccountSetup.birthdayPicker)).firstMatch
        calendar.collectionViews.buttons.firstMatch.tapWhenReady()
        let outside = buttons[UITestLabel.popoverDismiss]
        if outside.exists { outside.tap() }
    }
}
