import XCTest

extension XCUIApplication {
    private static let yearWheel = 2
    private static let adultYear = "1990"
    private static let margin = 0.03
    private static let email = "a@b.co"
    private static let username = "new_user"

    /// Turns the birthday's year wheel to an adult's, which counts as picking it.
    @MainActor
    func pickAnAdultBirthday() {
        let wheel = pickerWheels.element(boundBy: Self.yearWheel)
        scrollBesideTheWheel(to: wheel)
        wheel.adjust(toPickerWheelValue: Self.adultYear)
        // iOS 18's wheel keeps turning a moment after it reports the year, and a tap then is lost, so it waits for the wheel.
        waitForStillness()
    }

    /// Scrolls the setup page by its margin, since a drag that starts on the birthday turns its wheels instead.
    @MainActor
    func scrollBesideTheWheel(to element: XCUIElement) {
        let start = coordinate(withNormalizedOffset: CGVector(dx: Self.margin, dy: 0.6))
        let end = coordinate(withNormalizedOffset: CGVector(dx: Self.margin, dy: 0.3))
        var drags = 0
        while !isUncovered(element), drags < UITimeout.swipes {
            start.press(forDuration: UITimeout.poll, thenDragTo: end)
            drags += 1
        }
        XCTAssertTrue(element.isHittable, "\(element) never scrolled into view")
    }

    /// Signs in with an emailed code, which leads to making an account.
    @MainActor
    func signInWithEmail() {
        buttons[AccessibilityID.SignIn.email].tapWhenReady()
        textFields[AccessibilityID.Form.emailField].tapAndType(Self.email)
        buttons[AccessibilityID.Form.emailSubmit].tap()
        textFields[AccessibilityID.Form.codeField].tapAndType(UILaunch.validCode)
        XCTAssertTrue(textFields[AccessibilityID.AccountSetup.usernameField].appears(timeout: UITimeout.element))
    }

    /// Signs in with an emailed code and makes a new account.
    @MainActor
    func signUp() {
        signInWithEmail()
        fillInNewAccount(username: Self.username)
        createAccount()
    }

    /// Makes the account the form was filled in for, which leads to picking shows.
    @MainActor
    func createAccount() {
        let submit = buttons[AccessibilityID.Form.submit]
        // At the largest text sizes the button follows the form instead of floating over it.
        scrollBesideTheWheel(to: submit)
        submit.tap()
        // iOS 18's year wheel can still be settling, and takes the first tap to stop.
        if !buttons[AccessibilityID.FirstPicks.skip].appears(timeout: UITimeout.navigation) { submit.tap() }
    }

    /// Goes past what a new member is asked to pick.
    @MainActor
    func skipFirstPicks() {
        buttons[AccessibilityID.FirstPicks.skip].tapWhenReady()
    }

    /// Answers the new-account form, leaving Create Account to tap.
    @MainActor
    func fillInNewAccount(username: String) {
        let field = textFields[AccessibilityID.AccountSetup.usernameField]
        XCTAssertTrue(field.appears(timeout: UITimeout.element))
        field.clearAndTypeText(username + "\n")
        XCTAssertTrue(staticTexts[AccessibilityID.AccountSetup.usernameAvailable].appears(timeout: UITimeout.element))
        XCTAssertTrue(keyboards.firstMatch.disappears(timeout: UITimeout.element))
        pickAnAdultBirthday()
    }
}
