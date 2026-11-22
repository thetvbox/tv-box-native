import Foundation
import Testing
@testable import TVBoxIntents

struct WaitingEpisodeTests {
    @Test func anEpisodeKnowsItsCodeProgressAndShow() {
        let episode = IntentFixtures.severance

        #expect(episode.code == "S2 E5")
        #expect(episode.progress > 0.7)
        #expect(episode.id == 1)
        #expect(episode.show == ShowEntity(id: 1, name: "Severance", posterPath: "/sev.jpg"))
        #expect(IntentFixtures.bear.progress == 0)
    }

    @Test func aShowIsSharedAsItsWebPageAndShowsItsPoster() async throws {
        let show = IntentFixtures.severance.show

        #expect(show.displayRepresentation.image != nil)
        #expect(show.attributeSet.displayName == "Severance")
        #expect(Set([show, show]).count == 1)
        let link = try await show.exported(as: .url)
        #expect(try #require(String(bytes: link, encoding: .utf8)).contains("/show/1"))
    }

    @Test func errorsSayWhatWentWrongInWords() {
        let messages: [WatchNextError] = [
            .signedOut,
            .nothingWaiting(showName: "Lost"),
            .noSuchEpisode(showName: "Lost", season: 9, number: 1),
            .saveFailed(message: "Offline")
        ]

        #expect(Set(messages.map { String(localized: $0.localizedStringResource) }).count == messages.count)
    }

    @Test func aMarkedEpisodeSaysWhatComesNext() {
        let caughtUp = MarkedEpisode(showName: "Lost", season: 6, number: 18, next: nil)
        let more = MarkedEpisode(showName: "Severance", season: 2, number: 4, next: IntentFixtures.severance)

        #expect(String(localized: caughtUp.summary).contains("caught up"))
        #expect(String(localized: more.summary).contains("S2 E5"))
        #expect(String(localized: WhatsNextIntent.dialog(for: [IntentFixtures.severance])).contains("Severance S2 E5"))
        #expect(String(localized: WhatsNextIntent.dialog(for: [])).contains("caught up"))
        #expect(String(localized: more.spokenSummary).contains("season 2, episode 5"))
        #expect(String(localized: caughtUp.spokenSummary).contains("season 6, episode 18"))
        #expect(String(localized: WhatsNextIntent.spokenDialog(for: [IntentFixtures.severance])).contains("Severance, season 2, episode 5"))
        _ = more.dialog
        _ = WhatsNextIntent.intentDialog(for: [])
    }
}

struct GlanceLinkTests {
    @Test func aShowLinkRoundTripsAndOtherLinksAreIgnored() throws {
        let show = IntentFixtures.severance.show
        let link = try #require(GlanceLink.url(for: show))

        #expect(GlanceLink.show(from: link) == show)
        #expect(GlanceLink.show(from: try #require(URL(string: "https://example.com/show?id=1"))) == nil)
        #expect(GlanceLink.show(from: try #require(URL(string: "tvbox://show?name=Lost"))) == nil)
    }
}
