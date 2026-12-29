import XCTest

/// What someone is asked right after they make an account.
final class FirstPicksUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func join(_ extraArguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.needsAccount, extraArguments: extraArguments)
        app.fillInNewAccount(username: "new_user")
        app.createAccount()
        XCTAssertTrue(show(ShowID.bear, in: app).appears(timeout: UITimeout.element))
        return app
    }

    @MainActor
    private func show(_ id: Int, in app: XCUIApplication) -> XCUIElement {
        app.buttons[AccessibilityID.FirstPicks.show(id)]
    }

    @MainActor
    func testPickingPopularAndFoundShowsPutsThemOnHomeWithOneUndo() {
        let app = join()
        let add = app.buttons[AccessibilityID.Form.submit]
        XCTAssertFalse(add.isEnabled)
        show(ShowID.bear, in: app).tap()
        XCTAssertTrue(show(ShowID.bear, in: app).waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))

        app.searchFields.firstMatch.tapAndType("Slow Horses")
        let found = show(ShowID.slowHorses, in: app)
        found.tapWhenReady()
        XCTAssertTrue(add.waitForLabel(containing: "Add 2 Shows"))
        app.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.disappears(timeout: UITimeout.element))
        app.waitForStillness()
        add.tap()

        XCTAssertTrue(app.element(containing: "Added 2 shows to Continue Watching").appears(timeout: UITimeout.element))
        app.waitForHomeTile(ShowID.bear)
        XCTAssertTrue(app.buttons[AccessibilityID.Home.card(ShowID.slowHorses)].exists)
        app.tapUndo()
        XCTAssertTrue(app.buttons[AccessibilityID.Home.startShow(ShowID.bear)].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAPickThatDoesntSaveIsNamedAndStaysPicked() {
        let app = join([UILaunch.failArgument, Fault.startShow])
        show(ShowID.bear, in: app).tap()
        app.buttons[AccessibilityID.Form.submit].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Couldn't add The Bear").appears(timeout: UITimeout.element))
        XCTAssertTrue(show(ShowID.bear, in: app).isSelected)
        app.buttons[AccessibilityID.Form.submit].tap()
        app.waitForHomeTile(ShowID.bear)
    }

    @MainActor
    func testAFriendsCopiedInvitationOpensTheirProfileNext() {
        let app = join([UITestArgument.invited])
        app.buttons[AccessibilityID.FirstPicks.pasteInvite].tapWhenReady()
        XCTAssertTrue(app.anyElement(AccessibilityID.FirstPicks.invitedBy).waitForLabel(containing: "@ada"))

        app.buttons[AccessibilityID.FirstPicks.skip].tap()

        XCTAssertTrue(app.anyElement(AccessibilityID.MemberProfile.screen).appears(timeout: UITimeout.navigation))
        XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.follow].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testOfflineItSaysSoAndASearchThatFailsCanRunAgain() {
        let app = UILaunch.app(
            scenario: UILaunch.Scenario.needsAccount,
            extraArguments: [UILaunch.failArgument, Fault.trending, UILaunch.failArgument, Fault.searchShows]
        )
        app.fillInNewAccount(username: "new_user")
        app.createAccount()
        app.retry(AccessibilityID.FirstPicks.retry)
        XCTAssertTrue(show(ShowID.bear, in: app).appears(timeout: UITimeout.element))
        app.searchFields.firstMatch.tapAndType("Andor")
        app.retry(AccessibilityID.FirstPicks.retry)
        XCTAssertTrue(show(ShowID.andor, in: app).appears(timeout: UITimeout.element))
    }

    @MainActor
    func testItPassesTheAudit() throws {
        let app = join()
        show(ShowID.bear, in: app).tap()
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testItPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = join(UILaunch.darkLargestArguments)
        show(ShowID.bear, in: app).tap()
        try audit(app)
    }
}
