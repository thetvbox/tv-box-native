import Foundation
import SwiftUI
import Testing
@testable import TVBoxIntents

@MainActor
@Suite(.serialized)
struct IntentsTests {
    private static let service: FakeWatchNextService = {
        let fake = FakeWatchNextService()
        WatchNextRegistry.register(fake)
        return fake
    }()

    private var service: FakeWatchNextService {
        Self.service.configure { $0 = FakeWatchNextService.State() }
        return Self.service
    }

    @Test func theNextEpisodeOfAShowIsLogged() async throws {
        let service = service

        _ = try await LogNextEpisodeIntent(show: IntentFixtures.severance.show).perform()

        #expect(service.current.marked == ["next 1"])
    }

    @Test func upNextLogsTheTopShowOrSaysNothingIsWaiting() async throws {
        let service = service
        _ = try await LogUpNextIntent().perform()
        service.configure { $0.waiting = [IntentFixtures.bear, IntentFixtures.severance] }

        _ = try await LogUpNextIntent().perform()

        #expect(service.current.marked == ["next 2"])
    }

    @Test func anEpisodeIsLoggedBySeasonAndNumber() async throws {
        let service = service
        let intent = LogEpisodeIntent()
        intent.show = IntentFixtures.bear.show
        intent.season = 1
        intent.number = 3

        _ = try await intent.perform()

        #expect(service.current.marked == ["2 S1 E3"])
    }

    @Test func aFailedLogPassesTheReasonOn() async {
        service.configure { $0.failure = .signedOut }

        await #expect(throws: WatchNextError.signedOut) { try await LogNextEpisodeIntent(show: IntentFixtures.bear.show).perform() }
    }

    @Test func whatsNextListsTheWaitingShowsAndAShowOpens() async throws {
        let service = service
        service.configure { $0.waiting = [IntentFixtures.severance] }

        _ = try await WhatsNextIntent().perform()
        let open = OpenShowIntent()
        open.target = IntentFixtures.bear.show
        _ = try await open.perform()

        #expect(service.current.opened == [2])
        #expect(ImageRenderer(content: UpNextSnippet(episodes: [IntentFixtures.severance])).cgImage != nil)
    }

    @Test func showsAreFoundByIDNameOrWhatIsWaiting() async throws {
        let service = service
        service.configure {
            $0.tracked = [IntentFixtures.severance.show, IntentFixtures.bear.show]
            $0.waiting = [IntentFixtures.bear]
        }
        let query = ShowEntityQuery()

        #expect(try await query.entities(for: [1]).map(\.name) == ["Severance"])
        service.configure { $0.catalog = [ShowEntity(id: 9, name: "Andor", posterPath: nil)] }
        #expect(try await query.entities(for: [2, 9, 10]).map(\.id) == [2, 9])
        #expect(try await query.entities(matching: "bear").map(\.id) == [2])
        #expect(try await query.suggestedEntities().map(\.id) == [2])
    }

    @Test func aShowIsAddedToTheWatchlistOnceAndSaysSo() async throws {
        let service = service
        let intent = AddToWatchlistIntent()
        intent.show = IntentFixtures.bear.show

        _ = try await intent.perform()
        _ = try await intent.perform()

        #expect(service.current.watchlist == [2])
        service.configure { $0.failure = .signedOut }
        await #expect(throws: WatchNextError.signedOut) { try await intent.perform() }
    }

    @Test func watchTimeAsksForThePeriodAndSaysTheTotalInWords() async throws {
        let service = service
        service.configure { $0.watchTime = WatchTimeSummary(episodes: 120, minutes: 5_700, year: 2026) }

        let lastYear = WatchTimeIntent()
        lastYear.period = .lastYear
        _ = try await lastYear.perform()
        _ = try await WatchTimeIntent().perform()

        #expect(service.current.periods == [.lastYear, .thisYear])
        let summaries = [
            WatchTimeSummary(episodes: 120, minutes: 5_700, year: 2026),
            WatchTimeSummary(episodes: 3, minutes: 150, year: nil),
            WatchTimeSummary(episodes: 0, minutes: 0, year: 2025),
            WatchTimeSummary(episodes: 0, minutes: 0, year: nil)
        ]
        let said = summaries.map { String(localized: WatchTimeIntent.dialog(for: $0)) }
        #expect(said == [
            "In 2026 you watched 120 episodes, about 95 hours.",
            "You've watched 3 episodes, about 3 hours.",
            "You haven't logged any episodes in 2025.",
            "You haven't logged any episodes yet."
        ])
    }

    @Test func eachPeriodNamesItsYear() {
        let now = Date(timeIntervalSince1970: 1_798_000_000)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt

        #expect(WatchTimePeriod.thisYear.year(now: now, calendar: calendar) == 2026)
        #expect(WatchTimePeriod.lastYear.year(now: now, calendar: calendar) == 2025)
        #expect(WatchTimePeriod.allTime.year(now: now, calendar: calendar) == nil)
    }
}
