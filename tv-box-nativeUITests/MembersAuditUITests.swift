import XCTest

final class MembersAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testFindPeopleInvitingAndAPrivateProfilePassTheAudit() throws {
        let app = UILaunch.findPeople(extraArguments: [UITestArgument.requests])
        XCTAssertTrue(app.buttons[AccessibilityID.Members.follow("ada")].appears(timeout: UITimeout.element))
        try audit(app, skipping: [.dynamicType, .textClipped])

        app.buttons[AccessibilityID.Members.invite].tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.Members.code).appears(timeout: UITimeout.element))
        try audit(app, skipping: .dynamicType)
        app.buttons["Close"].tap()

        app.findPerson("linus")
        app.buttons[AccessibilityID.Members.row("linus")].tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.MemberProfile.locked).appears(timeout: UITimeout.element))
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testFindPeopleAndRequestsPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.findPeople(extraArguments: [UITestArgument.requests] + UILaunch.darkLargestArguments)
        try audit(app, skipping: .textClipped)

        app.buttons[AccessibilityID.Members.requests].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Members.accept("katherine")].appears(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testWhatsNewPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: UILaunch.updatedArguments)
        XCTAssertTrue(app.buttons[AccessibilityID.Settings.whatsNewContinue].appears(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testWhatsNewPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.updatedArguments + UILaunch.darkLargestArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        XCTAssertTrue(app.buttons[AccessibilityID.Settings.whatsNewContinue].appears(timeout: UITimeout.element))
        try audit(app)
    }
}
