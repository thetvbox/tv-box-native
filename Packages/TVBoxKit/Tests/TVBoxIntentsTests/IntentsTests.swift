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
        #expect(try await query.entities(matching: "bear").map(\.id) == [2])
        #expect(try await query.suggestedEntities().map(\.id) == [2])
    }
}
