import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport
@testable import TVBoxImport

/// An interpreter answering as told, standing in for Apple Intelligence.
struct FakeInterpreter: HistoryInterpreter {
    var columns: ColumnMap?
    /// What it reads in any text; nil when it can't read.
    var claims: [WatchClaim]? = []
    var look: PictureLook?

    func columns(of rows: [[String]]) async -> ColumnMap? { columns }
    func claims(in text: String) async -> [WatchClaim]? { claims }
    func look(at picture: Data, words: String) async -> PictureLook? { look }
}

@MainActor
struct SmartImportTests {
    private let userID = UUID()
    private let tmdb = FakeTmdbService()
    private let watched = FakeWatchedBackend()
    private nonisolated static let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func summary(_ id: Int, _ name: String, year: String = "2022") -> TmdbShowSummary {
        TmdbFixtures.decode(TmdbShowSummary.self, [
            "id": id, "name": name, "poster_path": NSNull(), "first_air_date": "\(year)-01-01", "vote_average": 8.0, "genre_ids": [Int]()
        ])
    }

    /// Severance with two seasons (the second's last episode still to air), Silo, and an older show also called Silo.
    private func makeModel(interpreter: (any HistoryInterpreter)? = nil) -> ImportModel {
        let episodes = { (season: Int, count: Int, future: Int?) in
            (1 ... count).map { number in
                TmdbFixtures.episode(season: season, number: number, airDate: number == future ? "2099-01-01" : "2022-02-18")
            }
        }
        tmdb.configure { answers in
            answers.shows = [
                summary(95396, "Severance"), summary(1, "Silo"), summary(2, "Silo", year: "1999"), summary(3, "Slow Horses")
            ]
            answers.details = [
                95396: TmdbFixtures.showDetail(id: 95396, name: "Severance", seasons: [
                    TmdbFixtures.seasonSummary(number: 1, episodes: 3, airDate: "2022-02-18"),
                    TmdbFixtures.seasonSummary(number: 2, episodes: 3, airDate: "2025-01-17")
                ], episodes: 6),
                1: TmdbFixtures.showDetail(
                    id: 1, name: "Silo", seasons: [TmdbFixtures.seasonSummary(number: 1, episodes: 2, airDate: "2022-04-01")], episodes: 2
                ),
                2: TmdbFixtures.showDetail(id: 2, name: "Silo", episodes: 1),
                3: TmdbFixtures.showDetail(
                    id: 3, name: "Slow Horses", seasons: [TmdbFixtures.seasonSummary(number: 1, episodes: 2, airDate: "2022-04-01")],
                    episodes: 2
                )
            ]
            answers.seasons = [
                95396: [1: TmdbFixtures.seasonDetail(season: 1, episodes: episodes(1, 3, nil)),
                        2: TmdbFixtures.seasonDetail(season: 2, episodes: episodes(2, 3, 3))],
                1: [1: TmdbFixtures.seasonDetail(season: 1, episodes: episodes(1, 2, nil))],
                3: [1: TmdbFixtures.seasonDetail(season: 1, episodes: episodes(1, 2, nil))]
            ]
        }
        let reading = ImportReading(vision: FakeVision(), interpreter: interpreter, now: { Self.now })
        return ImportModel(
            userID: userID, tmdb: tmdb, library: ImportLibrary(watched: watched, saveForLater: { _ in }, refresh: {}), reading: reading
        )
    }

    private func review(of model: ImportModel) throws -> ImportReview {
        try #require(model.review)
    }

    @Test func oneNameAloneIsFoundEvenSpelledALittleWrong() async throws {
        let model = makeModel()

        await model.read([.text("Slow Horse")])
        #expect(try review(of: model).only?.id == 3)
        #expect(try review(of: model).only?.isUncertain == true)

        await model.read([.text("Zyxwv Quest")])
        #expect(model.phase == .unreadable(.noEpisodes))
    }

    @Test func notesBecomeEpisodesTMDBConfirmsWithSeasonsAndWholeShowsSpelledOut() async throws {
        let model = makeModel()

        await model.read([.text("Severance\nS1E2-9\nfinished severance\nS3E1\nSilo (2023)\nSlow Horse S1E1\nZyxwv Quest S1E1")])

        let review = try review(of: model)
        let severance = try #require(review.shows.first { $0.id == 95396 })
        #expect(severance.episodes.map { "S\($0.season)E\($0.episode)" } == ["S1E1", "S1E2", "S1E3", "S2E1", "S2E2", "S3E1"])
        #expect(!severance.isUncertain)
        #expect(review.undecided.map(\.id) == [1])
        let horses = try #require(review.shows.first { $0.id == 3 })
        #expect(horses.isUncertain)
        #expect(review.missing.map(\.title) == ["Zyxwv Quest"])
        #expect(review.source == .document)
        #expect(review.undatedCount == 7)
        #expect(model.isIntelligent == false)
    }

    @Test func aNameSeveralShowsShareIsCheckedAndCanBeReadAsAnother() async throws {
        let model = makeModel()
        await model.read([.text("Silo S1E1")])
        let silo = try #require(try review(of: model).shows.first)
        #expect(silo.isUncertain)
        #expect(silo.alternatives.first?.id == 2)

        await model.choose(ShowRef(id: 1, name: "Silo", posterPath: nil), for: silo)
        #expect(try review(of: model).shows.first?.isUncertain == false)

        await model.read([.text("Silo S1E1")])
        let again = try #require(try review(of: model).shows.first)
        model.confirm(again)
        #expect(try review(of: model).shows.first?.isUncertain == false)
        model.remove(again)
        #expect(try review(of: model).shows.isEmpty)
    }

    @Test func aShowOnlyNamedGetsEveryAiredEpisodeInOneTap() async throws {
        let model = makeModel()
        await model.read([.text("Severance")])
        let named = try #require(try review(of: model).undecided.first)

        await model.addAllEpisodes(of: [named])

        let review = try review(of: model)
        #expect(review.undecided.isEmpty)
        #expect(review.shows.first?.episodes.count == 5)
    }

    @Test func undatedEpisodesAreSavedOnTheDayChosenOrAsDateUnknown() async throws {
        let day = Date(timeIntervalSince1970: 1_700_000_000)
        let model = makeModel()
        await model.read([.text("Severance S1E1\nSeverance S1E2 on 2023-01-05")])

        await model.save(undated: .day(day))

        let rows = try #require(watched.imported.first)
        #expect(rows.first { $0.episodeNumber == 1 }?.watchedAt == day)
        #expect(rows.first { $0.episodeNumber == 1 }?.watchedAtUnknown == false)
        #expect(rows.first { $0.episodeNumber == 2 }?.watchedAt != day)
    }

    @Test func appleIntelligenceReadsOnlyShowsTheTextNamesAndTheRulesAddWhatItMissed() async throws {
        let invented = WatchClaim(title: "Made Up Show", span: .show)
        let read = WatchClaim(title: "severance", span: .episodes(season: 2, first: 1, last: 2))
        let model = makeModel(interpreter: FakeInterpreter(claims: [invented, read]))

        await model.read([.text("I watched Severance s2 eps 1 and 2 last week\nSilo S1E2")])

        let review = try review(of: model)
        #expect(model.isIntelligent)
        #expect(review.shows.map(\.id).sorted() == [1, 95396])
        #expect(review.shows.first { $0.id == 95396 }?.episodes.count == 2)
    }

    @Test func episodesWrittenOutAreReadExactlyWhateverTheModelSays() async throws {
        let wrong = WatchClaim(title: "Severance", span: .episodes(season: 1, first: 1, last: 1))
        let model = makeModel(interpreter: FakeInterpreter(claims: [wrong]))

        await model.read([.text("Severance - Season 1\nSilo S1E1")])

        #expect(try review(of: model).show(95396)?.episodes.count == 3)
    }

    @Test func appleIntelligenceNamesColumnsTheRulesDontKnow() async throws {
        let rows = "Programa\tTemporada\tCapítulo\nSeverance\t1\t3\nSilo\t1\t2"
        let mapped = makeModel(interpreter: FakeInterpreter(columns: ColumnMap(show: 0, season: 1, episode: 2)))
        await mapped.read([.text(rows)])
        #expect(try review(of: mapped).episodeCount == 2)

        let outOfRange = makeModel(interpreter: FakeInterpreter(columns: ColumnMap(show: 7)))
        await outOfRange.read([.text(rows)])
        #expect(outOfRange.phase == .unreadable(.noEpisodes))
    }

    @Test func chunksKeepWholeLinesAndNamesCompareLooselyButFairly() {
        let long = (1 ... 400).map { "Show number \($0) S1E1" }.joined(separator: "\n")
        let chunks = ClaimReader.chunks(of: long)

        #expect(chunks.count > 1)
        #expect(chunks.allSatisfy { $0.count <= ImportConstants.chunkCharacters + 40 })
        #expect(chunks.joined().split(separator: "\n").count == 400)
        #expect(TitleKey("The Office (US)").contains(TitleKey("office")))
        #expect(!TitleKey("Andor").contains(TitleKey("The Bear")))
        #expect(!TitleKey("A").contains(TitleKey("")))
        #expect(TitleKey("Shōgun").similarity(to: TitleKey("SHOGUN")) == 1)
        #expect(TitleKey("Severence").similarity(to: TitleKey("Severance")) > 0.8)
        #expect(TitleKey("").similarity(to: TitleKey("")) == 0)
        #expect(ColumnMap(show: 0, date: 3).fits(width: 3) == false)
    }

    @Test func aShowCanBeReviewedByHandForPreviews() {
        let show = ReviewedShow(show: ShowRef(id: 1, name: "Silo", posterPath: nil), seasons: [], episodes: [],
                                alternatives: [ShowRef(id: 2, name: "Silo", posterPath: nil)])

        #expect(show.isUncertain)
        #expect(show.confirmed.isUncertain == false)
    }

    @Test func theBestMatchPrefersTheYearGivenThenAnExactNameThenACloseOne() {
        let results = [summary(1, "Silo"), summary(2, "Silo", year: "1999"), summary(3, "Sila")]

        #expect(ShowMatcher.best(of: results, for: "Silo", year: 1999) == .init(id: 2, alternatives: [], isExact: true))
        #expect(ShowMatcher.best(of: results, for: "Silo", year: nil)?.isExact == false)
        #expect(ShowMatcher.best(of: [summary(4, "The Bear")], for: "Bear", year: nil)?.isExact == true)
        #expect(ShowMatcher.best(of: results, for: "Sylo", year: nil)?.id == 1)
        #expect(ShowMatcher.best(of: results, for: "Something Else", year: nil) == nil)
    }
}
