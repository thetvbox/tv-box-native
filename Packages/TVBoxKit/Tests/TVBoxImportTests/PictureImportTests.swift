import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport
@testable import TVBoxImport

/// A photo of the poster of You on a web page, as the member's phone read it, and everything that must not come of it.
@MainActor
struct PictureImportTests {
    private let userID = UUID()
    private let tmdb = FakeTmdbService()
    private let watched = FakeWatchedBackend()
    private nonisolated static let now = Date(timeIntervalSince1970: 1_800_000_000)
    private nonisolated static let you = 78191

    private static let page = [
        PictureWords(text: "TO THE LAST BREATH", height: 0.02), PictureWords(text: "YOU", height: 0.09),
        PictureWords(text: "les killer", height: 0.02), PictureWords(text: "A NETFLIX SERIES", height: 0.02),
        PictureWords(text: "ONLYON NETFLIX APRIL 24", height: 0.02), PictureWords(text: "You Rotten Tomatoes", height: 0.02),
        PictureWords(text: "Rotten Tomatoes", height: 0.02), PictureWords(text: "Share", height: 0.01),
        PictureWords(text: "Save", height: 0.01)
    ]

    private func summary(_ id: Int, _ name: String, poster: String?) -> TmdbShowSummary {
        TmdbFixtures.decode(TmdbShowSummary.self, [
            "id": id, "name": name, "poster_path": poster as Any? ?? NSNull(), "first_air_date": "2018-09-09", "vote_average": 8.0,
            "genre_ids": [Int]()
        ])
    }

    private func season(_ number: Int, poster: String?) -> TmdbSeasonSummary {
        TmdbFixtures.decode(TmdbSeasonSummary.self, [
            "id": number, "season_number": number, "name": "Season \(number)", "episode_count": 2,
            "poster_path": poster as Any? ?? NSNull(), "air_date": "2018-09-09"
        ])
    }

    /// You, with a poster per season, beside a talk show by the same name and a real show called Rotten Tomatoes.
    private func makeModel(
        words: [PictureWords] = page, distances: [String: Double] = [:], interpreter: (any HistoryInterpreter)? = nil,
        saved: @escaping @MainActor (ShowRef) async throws -> Void = { _ in }
    ) -> ImportModel {
        let episodes = { (season: Int) in [1, 2].map { TmdbFixtures.episode(season: season, number: $0, airDate: "2018-09-09") } }
        tmdb.configure { answers in
            answers.shows = [
                summary(1, "You", poster: "/other.jpg"), summary(Self.you, "You", poster: "/you.jpg"),
                summary(2, "Rotten Tomatoes", poster: "/rt.jpg")
            ]
            answers.details = [
                Self.you: TmdbFixtures.showDetail(id: Self.you, name: "You", seasons: [
                    TmdbFixtures.seasonSummary(number: 0, episodes: 3), season(1, poster: "/s1.jpg"), season(2, poster: "/s2.jpg"),
                    TmdbFixtures.seasonSummary(number: 3, episodes: 8, airDate: "2099-01-01")
                ], episodes: 4),
                1: TmdbFixtures.showDetail(id: 1, name: "You", episodes: 1),
                2: TmdbFixtures.showDetail(id: 2, name: "Rotten Tomatoes", episodes: 1)
            ]
            answers.seasons = [Self.you: [
                1: TmdbFixtures.seasonDetail(season: 1, episodes: episodes(1)),
                2: TmdbFixtures.seasonDetail(season: 2, episodes: episodes(2))
            ]]
        }
        let vision = FakeVision(image: words.map(\.text).joined(separator: "\n"), words: words, distances: distances)
        let reading = ImportReading(vision: vision, interpreter: interpreter, now: { Self.now })
        let library = ImportLibrary(watched: watched, saveForLater: saved, refresh: {})
        return ImportModel(userID: userID, tmdb: tmdb, library: library, reading: reading)
    }

    private func review(of model: ImportModel) throws -> ImportReview {
        try #require(model.review)
    }

    @Test func aPhotoOfAPosterIsThatShowAloneWithNothingMarkedWatched() async throws {
        let model = makeModel(distances: ["/other.jpg": 1.1, "/you.jpg": 0.8, "/s1.jpg": 1.0, "/s2.jpg": 0.45, "/rt.jpg": 1.2])

        await model.read([.image(Data([1]))])

        let review = try review(of: model)
        let show = try #require(review.only)
        #expect(show.id == Self.you)
        #expect(show.isPictured)
        #expect(show.picturedSeason == 2)
        #expect(show.isUndecided)
        #expect(show.year == 2020)
        #expect(show.seasons.map(\.number) == [1, 2])
        #expect(review.missing.isEmpty)
        #expect(!review.isReady)
        #expect(model.pictures == [Data([1])])
    }

    @Test func aPosterThatMatchesNothingGoesByItsBiggestWordsOnlyWhenTheyStandOut() async throws {
        let model = makeModel(distances: ["/you.jpg": 1.1])
        await model.read([.image(Data())])
        #expect(try review(of: model).only?.show.name == "You")
        #expect(try review(of: model).only?.picturedSeason == nil)

        let list = makeModel(words: [PictureWords(text: "You", height: 0.02), PictureWords(text: "Rotten", height: 0.02)])
        await list.read([.image(Data())])
        #expect(try review(of: list).only?.isPictured == false)

        let nothing = makeModel(words: [PictureWords(text: "EXIT", height: 0.3), PictureWords(text: "Way out", height: 0.02)])
        await nothing.read([.image(Data())])
        #expect(nothing.phase == .unreadable(.noEpisodes))
    }

    @Test func appleIntelligencesEyesDecideWhatAPictureIs() async throws {
        let poster = makeModel(
            distances: ["/you.jpg": 0.5], interpreter: FakeInterpreter(look: PictureLook(kind: .poster, titles: ["YOU"]))
        )
        await poster.read([.image(Data())])
        #expect(try review(of: poster).only?.id == Self.you)

        let grid = makeModel(interpreter: FakeInterpreter(look: PictureLook(kind: .shows, titles: ["You", "Rotten Tomatoes"])))
        await grid.read([.image(Data())])
        #expect(try review(of: grid).undecided.count == 2)

        let unknown = makeModel(interpreter: FakeInterpreter(look: PictureLook(kind: .poster, titles: ["Nothing Like It"])))
        await unknown.read([.image(Data())])
        #expect(unknown.phase == .unreadable(.noEpisodes))
    }

    @Test func aPictureOfWhatWasWatchedKeepsOnlyTheShowsSeenInIt() async throws {
        let lines = ["You S1E1", "Up next in 3 days", "Trending S2E2"].map { PictureWords(text: $0, height: 0.02) }
        let look = PictureLook(kind: .watched, titles: ["You", "Rotten Tomatoes"])
        let model = makeModel(words: lines, interpreter: FakeInterpreter(claims: nil, look: look))

        await model.read([.image(Data())])

        let review = try review(of: model)
        #expect(review.shows.map(\.show.name) == ["You"])
        #expect(review.undecided.map(\.show.name) == ["Rotten Tomatoes"])
        #expect(review.missing.isEmpty)
        #expect(review.only == nil)
    }

    @Test func seasonsArePickedAndLetGoAndKeepTheDatesTheyHad() async throws {
        let model = makeModel(distances: ["/you.jpg": 0.5])
        await model.read([.image(Data())])
        await model.setSeasons([1], of: try #require(try review(of: model).only))
        let first = try #require(try review(of: model).show(Self.you))
        #expect(first.seasons.map(\.id) == [1, 2])
        #expect(first.episodeCount(inSeason: 1) == 2)
        #expect(first.episodeCount(inSeason: 2) == 0)
        #expect(try review(of: model).only?.id == Self.you)

        await model.setSeasons([], of: first)
        #expect(try review(of: model).undecided.count == 1)

        let dated = makeModel()
        await dated.read([.text("You S1E1 on 2019-01-05")])
        dated.confirm(try #require(try review(of: dated).shows.first))
        await dated.choose(ShowRef(id: Self.you, name: "You", posterPath: nil), for: try #require(try review(of: dated).shows.first))
        await dated.setSeasons([1], of: try #require(try review(of: dated).shows.first))
        #expect(try review(of: dated).shows.first?.undatedCount == 1)
    }

    @Test func aShowForLaterGoesToTheWatchlistAndNothingIsMarkedWatched() async throws {
        var saved: [ShowRef] = []
        let model = makeModel(distances: ["/you.jpg": 0.5]) { saved.append($0) }
        await model.read([.image(Data())])

        model.saveForLater([try #require(try review(of: model).only)])
        #expect(try review(of: model).isReady)
        await model.save()

        #expect(saved.map(\.id) == [Self.you])
        #expect(watched.imported.isEmpty)
        #expect(model.phase == .finished(ImportOutcome(added: 0, shows: [], saved: saved)))
        model.saveForLater([])
        model.startOver()
        #expect(model.pictures.isEmpty)
    }

    @Test func seasonsThatCantBeLoadedSaySo() async throws {
        let model = makeModel(distances: ["/you.jpg": 0.5])
        await model.read([.image(Data())])
        tmdb.configure { $0.failure = .notFound }

        await model.setSeasons([1], of: try #require(try review(of: model).only))
        #expect(model.problem?.contains("You") == true)
        model.dismissProblem()
        #expect(model.problem == nil)
        #expect(try review(of: model).undecided.count == 1, "Nothing was picked")
        await model.add(ShowRef(id: 9, name: "Silo", posterPath: nil))
        #expect(model.problem?.contains("Silo") == true)
        #expect(try review(of: model).undecided.count == 1)
    }

    @Test func aMissingNameIsPointedAtTheRightShowWithWhatWasWatched() async throws {
        let model = makeModel()
        await model.read([.text("Yuo Netflix S1E1\nRotten Tomatoes")])
        let missing = try #require(try review(of: model).missing.first)
        #expect(missing.id == MissingShow(title: "Yuo Netflix").id)

        let found = try await model.search("You")
        await model.add(try #require(found.first { $0.id == Self.you }).ref, for: missing)

        let review = try review(of: model)
        #expect(review.missing.isEmpty)
        #expect(review.shows.first?.episodes.count == 1)

        await model.add(ShowRef(id: 1, name: "You", posterPath: nil))
        #expect(try self.review(of: model).undecided.map(\.id).contains(1))
    }

    @Test func titlesOnTwoLinesAreTriedTogether() {
        let words = [
            PictureWords(text: "STRANGER", height: 0.05), PictureWords(text: "THINGS", height: 0.045),
            PictureWords(text: "Only on Netflix", height: 0.05), PictureWords(text: "One last adventure", height: 0.01)
        ]
        #expect(PosterFinder.phrases(in: words) == ["STRANGER THINGS", "STRANGER", "THINGS", "One last adventure"])
        #expect(PosterFinder.phrases(in: []).isEmpty)
        #expect(!PosterFinder.standsOut([]))
        #expect(PosterFinder.standsOut([PictureWords(text: "YOU", height: 0.1)]))
    }
}
