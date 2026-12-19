import Foundation
import Testing
@testable import TVBoxImport

struct KnownHistoryTests {
    private static let tvTimeHeader = [
        "updated_at", "key", "created_at", "s_id", "bulk_type", "ep_no", "runtime", "s_no", "is_special", "series_name",
        "season_number", "episode_number"
    ].joined(separator: ",")

    private func tvTime(_ rows: [String]) -> Data {
        Data(([Self.tvTimeHeader] + rows).joined(separator: "\r\n").utf8)
    }

    private func read(_ data: Data) throws -> ImportedHistory {
        try #require(KnownHistory.read(text: String(bytes: data, encoding: .utf8) ?? "", data: data))
    }

    @Test func tvTimesExportGivesFirstWatchesWithTheirDatesAndLeavesFilledInOnesUndated() throws {
        let history = try read(tvTime([
            "2026-07-11 10:33:08,tracking-stats,2026-07-11 10:33:08,,,,,,,,,",
            "2026-07-11 10:40:29,user-series-1,2026-07-11 10:33:08,371572,,,,,,House of the Dragon,,",
            "2026-07-11 10:41:08,watch-episode-1-2,2026-07-11 10:41:08,371572,,8,3600,2,,House of the Dragon,2,8",
            "2026-07-11 10:41:09,watch-episode-1-3,2026-07-11 10:41:09,371572,fill-previous,,2700,,,House of the Dragon,2,7",
            "2026-07-12 10:00:00,rewatch-episode-1-2,2026-07-12 10:00:00,371572,,8,3600,2,,House of the Dragon,2,8",
            "2026-07-11 10:42:00,watch-episode-2-1,2026-07-11 10:42:00,1,,1,,0,true,House of the Dragon,0,1",
            "2026-07-11 10:43:00,watch-episode-3-1,2026-07-11 10:43:00,9,,,,,,\"Love, Death & Robots\",1,1"
        ]))

        #expect(history.source == .tvTime)
        #expect(history.source.name == "TV Time")
        #expect(history.shows.map(\.id.title) == ["House of the Dragon", "Love, Death & Robots"])
        let dragon = try #require(history.shows.first)
        #expect(dragon.id.tvdb == 371572)
        #expect(dragon.episodes.map(\.episode) == [7, 8])
        #expect(dragon.episodes.first?.watchedAt == nil)
        #expect(dragon.episodes.last?.watchedAt == Date(timeIntervalSince1970: 1_783_766_468))
        #expect(dragon.episodes.last?.runtimeMinutes == 60)
    }

    @Test func tvTimesMicrosecondTimesFallbackNumbersAndQuotedQuotesAreRead() throws {
        let history = try read(tvTime([#"1783766085628696,watch-episode-1,,5,,3,,1,,"The ""Witcher""",,"#]))

        #expect(history.shows.first?.id.title == #"The "Witcher""#)
        let episode = try #require(history.shows.first?.episodes.first)
        #expect(episode.season == 1)
        #expect(episode.episode == 3)
        #expect(episode.watchedAt?.timeIntervalSince1970.rounded() == 1_783_766_086)
    }

    @Test func traktHistoryKeepsTmdbIDsAndTheEarliestWatchOfAnEpisode() throws {
        let json = """
        [{"type":"episode","watched_at":"2025-03-02T20:00:00.000Z","episode":{"season":1,"number":1,"runtime":50},
          "show":{"title":"Severance","ids":{"tmdb":95396,"tvdb":371980}}},
         {"type":"episode","watched_at":"2024-01-01T20:00:00Z","episode":{"season":1,"number":1},
          "show":{"title":"Severance","ids":{"tmdb":95396,"tvdb":371980}}},
         {"type":"movie","watched_at":"2024-01-01T20:00:00Z","movie":{"title":"Dune"}}]
        """
        let history = try read(Data(json.utf8))

        #expect(history.source == .trakt)
        #expect(history.source.name == "Trakt")
        let episode = try #require(history.shows.first?.episodes.first)
        #expect(history.shows.first?.id.tmdb == 95396)
        #expect(history.shows.flatMap(\.episodes).count == 1)
        #expect(episode.watchedAt == Date(timeIntervalSince1970: 1_704_139_200))
    }

    @Test func eachProblemSaysWhatToDoNext() {
        #expect(ImportError.unrecognizedFile.message.contains("couldn't read"))
        #expect(ImportError.noEpisodes.message.contains("any shows"))
    }

    @Test func otherTextIsntATrackersHistory() {
        #expect(KnownHistory.read(text: "name,age\nAda,36", data: Data()) == nil)
        #expect(KnownHistory.read(text: "{\"not\":\"a list\"}", data: Data("{\"not\":\"a list\"}".utf8)) == nil)
        #expect(KnownHistory.read(text: "[]", data: Data("[]".utf8)) == nil)
        #expect(KnownHistory.isTVTimeTracking("export/tracking-prod-records-v2.csv"))
        #expect(!KnownHistory.isTVTimeTracking("export/followed-tv-show.csv"))
    }
}
