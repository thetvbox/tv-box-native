import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport
@testable import TVBoxImport

/// Search's camera: a poster it knows on sight, a picture it has to work out, and one with no show in it.
@MainActor
struct ShowCameraTests {
    private struct Feed: CameraFeed {
        var picture: Data? = Data([1])
        func frame() async -> Data? { picture }
    }

    private struct Looker: HistoryInterpreter {
        let titles: [String]
        func columns(of rows: [[String]]) async -> ColumnMap? { nil }
        func claims(in text: String) async -> [WatchClaim]? { nil }
        func look(at picture: Data, words: String) async -> PictureLook? { PictureLook(kind: .shows, titles: titles) }
    }

    private let tmdb = FakeTmdbService()
    private let severance = ShowRef(id: 1, name: "Severance", posterPath: "/poster.jpg")

    init() {
        let shows = [(1, "Severance", "/s.jpg"), (2, "Silo", "/silo.jpg"), (3, "Dark", "/dark.jpg")].map { id, name, poster in
            TmdbFixtures.decode(TmdbShowSummary.self, ["id": id, "name": name, "poster_path": poster, "vote_average": 8])
        }
        tmdb.configure { answers in
            answers.search = { words in shows.filter { $0.name.localizedCaseInsensitiveContains(words) } }
            answers.details = Dictionary(uniqueKeysWithValues: shows.map { ($0.id, TmdbFixtures.showDetail(id: $0.id, name: $0.name)) })
        }
    }

    /// A camera that glances the given number of times, then stops as if its page had closed.
    private func model(
        _ words: [PictureWords], distances: [String: Double] = [:], interpreter: (any HistoryInterpreter)? = nil, glances: Int = 1
    ) -> ShowCameraModel {
        let vision = FakeVision(words: words, distances: distances)
        let spotter = ShowSpotter(tmdb: tmdb, reading: ImportReading(vision: vision, interpreter: interpreter))
        let left = Countdown(glances)
        return ShowCameraModel(spotter: spotter) { _ in if await left.isOver() { throw CancellationError() } }
    }

    private let poster = [
        PictureWords(text: "SEVERANCE", height: 0.2), PictureWords(text: "Apple TV", height: 0.02),
        PictureWords(text: "Now streaming", height: 0.02)
    ]

    @Test func aPosterItKnowsIsFoundWithNoButtonPressed() async {
        let model = model(poster, distances: ["/s.jpg": 0.5], glances: 3)

        await model.watch(Feed())

        #expect(model.phase == .found([severance], Data([1])))
        #expect(model.picture == Data([1]))
    }

    @Test func aGlanceNeverGuessesFromWordsAlone() async {
        let model = model(poster, distances: ["/s.jpg": 1.2])
        await model.watch(Feed())
        #expect(model.phase == .looking)
        #expect(model.picture == nil)
        await model.watch(Feed(picture: nil))
        #expect(model.phase == .looking)
    }

    @Test func takingAPictureWorksFromTheTitleToo() async {
        let model = model(poster)
        await model.capture(Feed(picture: nil))
        #expect(model.phase == .looking, "the camera hasn't seen anything yet")

        await model.capture(Feed())
        #expect(model.phase == .found([severance], Data([1])))

        await model.capture(Feed(picture: Data([2])))
        #expect(model.picture == Data([1]), "one picture at a time")
    }

    @Test func sayingItsNotTheOneKeepsItFromComingBack() async {
        let model = model(poster, distances: ["/s.jpg": 0.5])
        await model.watch(Feed())

        model.lookAgain()
        #expect(model.phase == .looking)
        await model.capture(Feed())
        #expect(model.phase == .nothing(Data([1])))
        model.lookAgain()
        #expect(model.phase == .looking)
    }

    @Test func aGlanceDoesntBringBackTheWrongOneEither() async {
        let model = model(poster, distances: ["/s.jpg": 0.5])
        await model.capture(Feed())
        model.lookAgain()

        await model.watch(Feed())

        #expect(model.phase == .looking)
    }

    @Test func severalShowsInOnePictureAreAllOffered() async {
        let model = model([], interpreter: Looker(titles: ["Dark", "Silo", "Not A Show"]))
        await model.read(Data([3]))
        guard case let .found(shows, _) = model.phase else { return #expect(Bool(false), "nothing found") }
        #expect(shows.map(\.name) == ["Dark", "Silo"])
    }

    @Test func aPictureWithNoShowSaysSo() async {
        let model = model([PictureWords(text: "Lunch menu", height: 0.1)])
        await model.read(Data([4]))
        #expect(model.phase == .nothing(Data([4])))
    }
}

private actor Countdown {
    private var left: Int

    init(_ left: Int) {
        self.left = left
    }

    func isOver() -> Bool {
        left -= 1
        return left < 0
    }
}
