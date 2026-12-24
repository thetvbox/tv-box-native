import XCTest

final class ShowRatingsUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTheGroupScoreAndTheSeasonsAverageOpenWhoRatedThem() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openShow()
        app.buttons[AccessibilityID.ShowDetail.groupScore].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Group Ratings"].appears(timeout: UITimeout.navigation))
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
    func testARatingFromSomeoneNoLongerInTheGroupSaysSo() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHomeTile(ShowID.shogun)
        app.buttons[AccessibilityID.Home.card(ShowID.shogun)].tap()

        app.buttons[AccessibilityID.ShowDetail.groupScore].tapWhenReady()

        XCTAssertTrue(app.element(containing: "A former member").appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testRatingASeasonEstimatesTheShowUntilTheShowIsRated() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openShow()
        let season = app.descendants(matching: .any)[AccessibilityID.ShowDetail.seasonRating]
        app.scroll(to: season)
        season.coordinate(withNormalizedOffset: CGVector(dx: 0.79, dy: 0.5)).tap()
        XCTAssertTrue(season.waitForValue("4 of 5 stars"))

        let rating = app.descendants(matching: .any)[AccessibilityID.ShowDetail.rating]
        app.scroll(to: rating, up: false, limit: UITimeout.longPageSwipes)
        XCTAssertTrue(rating.waitForValue("Not rated, estimated at 4 of 5 stars"))
        XCTAssertTrue(app.staticTexts[AccessibilityID.ShowDetail.estimatedRating].exists)
        rating.coordinate(withNormalizedOffset: CGVector(dx: 0.99, dy: 0.5)).tap()

        XCTAssertTrue(rating.waitForValue("5 of 5 stars"))
        XCTAssertTrue(app.staticTexts[AccessibilityID.ShowDetail.estimatedRating].disappears(timeout: UITimeout.element))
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
}
