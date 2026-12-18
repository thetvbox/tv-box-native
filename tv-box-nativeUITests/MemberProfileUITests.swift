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

        app.buttons[AccessibilityID.MemberProfile.follow].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.followers].waitForLabel(containing: "0 Followers"))
        app.buttons[AccessibilityID.Profile.following].tap()
        XCTAssertTrue(app.element(containing: "Jordan Lee").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testATenThousandEpisodeLibraryOpensItsProfileWithEveryRating() {
        let app = UILaunch.adasProfile(extraArguments: [UILaunch.heavyArgument])

        let rated = app.buttons[AccessibilityID.Profile.library("ratings")]
        app.scroll(to: rated)
        XCTAssertTrue(rated.label.contains("179"), "Ada's two ratings, the heavy library's 170, and seven fresh ones")
    }

    @MainActor
    func testACompareThatCannotLoadOffersToTryAgain() {
        let app = UILaunch.adasProfile(extraArguments: UILaunch.failArguments(Fault.adasRatings, after: 1))

        app.buttons[AccessibilityID.MemberProfile.compare].tap()
        app.retry(AccessibilityID.Compare.retry)

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Compare.match].waitForValue("72%"))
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
    func testTheirShowsOpenTheirDiaryOfTheShowWithItsRewatches() {
        let app = UILaunch.adasProfile()
        app.showSection("Diary")
        let andor = row(app, startingWith: "Andor")
        app.scroll(to: andor)

        andor.tap()

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.ShowDiary.screen].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(mentioning: "12 Episodes").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Rewatched").exists)
        app.navigationBars.buttons.element(boundBy: 0).tap()

        let shogun = row(app, startingWith: "Shōgun")
        app.scroll(to: shogun)
        shogun.tap()
        XCTAssertTrue(app.element(containing: "Season 1, Episode 1, Anjin").appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.ShowDiary.openShow].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testSomeoneElsesListCanBeOpenedButNotChanged() {
        let app = UILaunch.adasProfile()
        app.showSection("Lists")

        let list = row(app, startingWith: "Space and Spies")
        app.scroll(to: list)
        list.tap()

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.ListDetail.screen].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Andor").appears(timeout: UITimeout.element))
        XCTAssertFalse(app.overflowMenuButton.exists)
    }

    @MainActor
    func testHideSpoilersHoldsBackTheirEpisodeNamesPastYoursUntilTapped() {
        let app = UILaunch.adasProfile(extraArguments: [UILaunch.hideSpoilersArgument])
        app.showSection("Diary")
        let shogun = row(app, startingWith: "Shōgun")
        app.scroll(to: shogun)
        shogun.tap()

        XCTAssertTrue(app.element(containing: "Season 1, Episode 1, Anjin").appears(timeout: UITimeout.element))
        let second = app.buttons[AccessibilityID.ShowDiary.hiddenEpisode(season: 1, number: 2)]
        XCTAssertTrue(second.label.hasPrefix("Season 1, Episode 2, name hidden to avoid spoilers"))
        XCTAssertFalse(app.element(containing: "Servants of Two Masters").exists)
        second.tap()

        XCTAssertTrue(app.element(containing: "Season 1, Episode 2, Servants of Two Masters").appears(timeout: UITimeout.element))
    }
}
