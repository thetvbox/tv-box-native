import XCTest

final class MemberProfileUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func row(_ app: XCUIApplication, startingWith text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", text)).firstMatch
    }

    @MainActor
    func testFollowingAMemberFromTheirProfileCountsThemAsFollowed() {
        let app = UILaunch.adasProfile()
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.following].label.contains("1 Following"))

        app.buttons[AccessibilityID.MemberProfile.follow].tap()

        XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.follow].waitForLabel(containing: "Following"))
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.followers].waitForLabel(containing: "1 Follower"))
    }

    @MainActor
    func testCompareShowsTheTasteMatchAndTheBiggestDisagreementFirst() {
        let app = UILaunch.adasProfile()

        app.buttons[AccessibilityID.MemberProfile.compare].tap()

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Compare.match].waitForValue("72%"))
        let first = row(app, startingWith: "Andor, you 4.5 stars, @ada 3 stars")
        app.scroll(to: first)
        XCTAssertTrue(first.exists)
    }

    @MainActor
    func testTheirShowsOpenTheirDiaryOfTheShow() {
        let app = UILaunch.adasProfile()
        let andor = row(app, startingWith: "Andor")
        app.scroll(to: andor)

        andor.tap()

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.ShowDiary.screen].waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(app.element(mentioning: "12 Episodes").waitForExistence(timeout: UITimeout.element))
        app.buttons[AccessibilityID.ShowDiary.openShow].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].waitForExistence(timeout: UITimeout.element))
    }

    @MainActor
    func testSomeoneElsesListCanBeOpenedButNotChanged() {
        let app = UILaunch.adasProfile()
        app.scroll(to: app.buttons["Lists"])
        app.buttons["Lists"].tap()

        let list = row(app, startingWith: "Space and Spies")
        app.scroll(to: list)
        list.tap()

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.ListDetail.screen].waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Andor").waitForExistence(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.ListDetail.more].exists)
    }
}
