import XCTest

final class ShowRatingsUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testFriendsScoreAndTheSeasonsAverageOpenWhoRatedThem() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.friends])
        app.waitForHome()
        app.openShow()
        app.buttons[AccessibilityID.ShowDetail.groupScore].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Friends' Ratings"].appears(timeout: UITimeout.navigation))
        XCTAssertTrue(app.element(containing: "@ada").exists)
        app.buttons["Close"].tap()

        let season = app.buttons[AccessibilityID.ShowDetail.seasonGroupRating]
        app.scroll(to: season)
        season.tap()

        XCTAssertTrue(app.navigationBars["Season 2 Ratings"].appears(timeout: UITimeout.navigation))
        XCTAssertTrue(app.element(containing: "@ada").exists)
    }

    @MainActor
    func testAScoreOpensItsSiteInTheAppAndClosesBackToTheShow() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openShow()

        for site in [AccessibilityID.ShowDetail.imdb, AccessibilityID.ShowDetail.rottenTomatoes] {
            app.buttons[site].tapWhenReady()
            XCTAssertTrue(app.anyElement(AccessibilityID.browser).appears(timeout: UITimeout.navigation))
            app.closeBrowser()
            XCTAssertTrue(app.buttons[site].waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))
        }
    }

    @MainActor
    func testAShowWithNoRottenTomatoesScoreStillLinksToItsPage() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()
        app.searchField().tapAndType("Slow Horses")
        app.otherElements[AccessibilityID.Search.results].buttons.firstMatch.tapWhenReady()

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.rottenTomatoes].waitForLabel(containing: "Rotten Tomatoes reviews"))
    }

    @MainActor
    func testSomeoneYouDontFollowIsNeverNamedOnAShowsPage() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openShow()

        app.buttons[AccessibilityID.ShowDetail.groupScore].tapWhenReady()

        XCTAssertTrue(app.navigationBars["Friends' Ratings"].appears(timeout: UITimeout.navigation))
        XCTAssertFalse(app.element(containing: "@ada").exists)
    }

    @MainActor
    func testRatingASeasonEstimatesTheShowUntilTheShowIsRated() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openShow()
        let season = app.anyElement(AccessibilityID.ShowDetail.seasonRating)
        app.scroll(to: season)
        season.coordinate(withNormalizedOffset: CGVector(dx: 0.79, dy: 0.5)).tap()
        XCTAssertTrue(season.waitForValue("4 of 5 stars"))

        let rating = app.anyElement(AccessibilityID.ShowDetail.rating)
        app.scroll(to: rating, up: false, limit: UITimeout.longPageSwipes)
        XCTAssertTrue(rating.waitForValue("Not rated, estimated at 4 of 5 stars"))
        XCTAssertTrue(app.staticTexts[AccessibilityID.ShowDetail.estimatedRating].exists)
        rating.coordinate(withNormalizedOffset: CGVector(dx: 0.99, dy: 0.5)).tap()

        XCTAssertTrue(rating.waitForValue("5 of 5 stars"))
        XCTAssertTrue(app.staticTexts[AccessibilityID.ShowDetail.estimatedRating].disappears(timeout: UITimeout.element))
    }

    @MainActor
    func testFinishingAShowAsksForItsStarsOnce() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHomeTile(ShowID.bear)
        app.buttons[AccessibilityID.Home.card(ShowID.bear)].tap()
        let season = app.anyElement(AccessibilityID.ShowDetail.seasonMenu)
        app.tapMenu(season)

        let question = app.staticTexts["How was The Bear?"]
        app.scroll(to: question, up: false, limit: UITimeout.longPageSwipes)
        let stars = app.anyElement(AccessibilityID.ShowDetail.rating)
        stars.coordinate(withNormalizedOffset: CGVector(dx: 0.79, dy: 0.5)).tap()

        XCTAssertTrue(question.disappears(timeout: UITimeout.element))
        app.scroll(to: stars)
        XCTAssertTrue(stars.waitForValue("4 of 5 stars"))
    }

    @MainActor
    func testAFinishedShowIsRatedFromTheProfile() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.watchYears])
        let rated = app.buttons[AccessibilityID.Profile.library("ratings")]
        app.scroll(to: rated)
        XCTAssertTrue(rated.label.hasSuffix("to rate"))
        let before = rated.label
        rated.tap()

        let rate = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Rate '")).firstMatch
        XCTAssertTrue(rate.appears(timeout: UITimeout.navigation))
        let name = rate.label
        rate.tap()
        let save = app.buttons[AccessibilityID.Profile.ratingSave]
        XCTAssertTrue(save.appears(timeout: UITimeout.element))
        XCTAssertFalse(save.isEnabled, "nothing picked, nothing to save")
        let stars = app.anyElement(AccessibilityID.Profile.ratingStars)
        stars.coordinate(withNormalizedOffset: CGVector(dx: 0.79, dy: 0.5)).tap()
        XCTAssertTrue(stars.waitForValue("4 of 5 stars"))
        save.tap()
        XCTAssertTrue(app.element(containing: "2 of ").appears(timeout: UITimeout.element), "the next show slides in")
        app.buttons["Close"].tap()

        XCTAssertTrue(app.buttons[name].disappears(timeout: UITimeout.element))
        app.goBack()
        XCTAssertTrue(UIWait.until(UITimeout.element) { rated.label != before })
    }

    @MainActor
    func testARatingIsChangedFromTheRatingsPage() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)
        app.showSection("Ratings")
        let andor = app.button(startingWith: "Andor")
        app.scroll(to: andor)
        XCTAssertTrue(andor.label.contains("4.5 stars"), andor.label)
        andor.press(forDuration: UITimeout.longPress)
        app.buttons["Change Rating"].tapWhenReady()

        app.anyElement(AccessibilityID.Profile.ratingStars).coordinate(withNormalizedOffset: CGVector(dx: 0.39, dy: 0.5)).tap()
        app.buttons[AccessibilityID.Profile.ratingSave].tapWhenReady()

        XCTAssertTrue(app.buttons[AccessibilityID.Profile.ratingSave].disappears(timeout: UITimeout.element))
        XCTAssertTrue(app.button(startingWith: "Andor").waitForLabel(containing: "2 stars"))
    }

    @MainActor
    func testAGenreOpensSearchFilteredToIt() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openShow()
        let drama = app.buttons[AccessibilityID.ShowDetail.genre(18)]
        app.scroll(to: drama)
        drama.tap()

        XCTAssertTrue(app.navigationBars["Search"].appears(timeout: UITimeout.navigation))
        let filters = app.buttons[AccessibilityID.Search.filters]
        XCTAssertTrue(filters.appears(timeout: UITimeout.element))
        XCTAssertTrue(filters.waitForValue("1 filter on"))
    }

    @MainActor
    func testAShowAFriendRatedOnlyByItsSeasonsSaysSoAndYoursAsksForItsOwnStarsAtTheEnd() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openSearch()
        app.searchField().tapAndType("Andor")
        app.otherElements[AccessibilityID.Search.results].button(containing: "Andor").tapWhenReady()
        app.buttons[AccessibilityID.ShowDetail.groupScore].tapWhenReady()
        XCTAssertTrue(app.element(containing: "From 1 season rating").appears(timeout: UITimeout.navigation))
        app.buttons["Close"].tap()

        app.openTab("Home")
        app.buttons[AccessibilityID.Home.card(ShowID.shogun)].tapWhenReady()
        let season = app.anyElement(AccessibilityID.ShowDetail.seasonRating)
        app.scroll(to: season)
        season.coordinate(withNormalizedOffset: CGVector(dx: 0.79, dy: 0.5)).tap()
        XCTAssertTrue(season.waitForValue("4 of 5 stars"))
        app.chooseFromOverflowMenu("Mark All Watched")
        app.buttons["Today"].tapWhenReady()
        let question = app.staticTexts["How was Shōgun?"]
        app.scroll(to: question, up: false, limit: UITimeout.longPageSwipes)
        XCTAssertTrue(app.anyElement(AccessibilityID.ShowDetail.rating).waitForValue("Not rated, estimated at 4 of 5 stars"))

        app.openTab("Profile")
        app.showSection("Ratings")
        app.scroll(to: app.element(containing: "From 1 season rating"))
    }

    @MainActor
    func testManyFinishedShowsToRateShowAFewFirst() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.recap])
        app.showSection("Ratings")
        let all = app.button(startingWith: "Show All")
        app.scroll(to: all)
        all.tap()
        XCTAssertTrue(all.disappears(timeout: UITimeout.element))
    }
}
