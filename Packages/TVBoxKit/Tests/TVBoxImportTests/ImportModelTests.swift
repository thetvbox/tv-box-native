import Foundation
import Testing
import TVBoxData
import TVBoxImport
import TVBoxTestSupport

@MainActor
struct ImportModelTests {
    private let userID = UUID()
    private let tmdb = FakeTmdbService()
    private let watched = FakeWatchedBackend()

    private static let history = """
    [{"type":"episode","watched_at":"2025-03-02T20:00:00Z","episode":{"season":1,"number":1,"runtime":55},
      "show":{"title":"Severance","ids":{"tmdb":95396}}},
     {"type":"episode","watched_at":"2025-03-03T20:00:00Z","episode":{"season":1,"number":2},
      "show":{"title":"Severance","ids":{"tmdb":95396}}},
     {"type":"episode","episode":{"season":1,"number":1},"show":{"title":"The Bear","ids":{"tvdb":405578}}},
     {"type":"episode","watched_at":"2025-01-01T20:00:00Z","episode":{"season":2,"number":1},"show":{"title":"Shrinking","ids":{}}},
     {"type":"episode","watched_at":"2025-01-01T20:00:00Z","episode":{"season":1,"number":1},"show":{"title":"Nobody Knows","ids":{}}}]
    """

    private func show(_ id: Int, _ name: String) -> TmdbShowSummary {
        TmdbFixtures.showSummary(id, name, poster: nil, firstAired: "2022-02-18")
    }

    private func makeModel(refreshed: @escaping @MainActor () async -> Void = {}) -> ImportModel {
        tmdb.configure { answers in
            answers.details = [
                95396: TmdbFixtures.showDetail(id: 95396, name: "Severance", episodes: 19),
                136315: TmdbFixtures.showDetail(id: 136315, name: "The Bear", episodes: 28),
                136311: TmdbFixtures.showDetail(id: 136311, name: "Shrinking", episodes: 22)
            ]
            answers.found = [405578: show(136315, "The Bear")]
            answers.shows = [show(1, "Shrinking Violets"), show(136311, "shrinking")]
        }
        let reading = ImportReading(vision: FakeVision(), interpreter: nil, now: { Date(timeIntervalSince1970: 1_800_000_000) })
        return ImportModel(
            userID: userID, tmdb: tmdb, library: ImportLibrary(watched: watched, saveForLater: { _ in }, refresh: refreshed),
            reading: reading
        )
    }

    @Test func readingAHistoryFindsEachShowByItsBestIDAndListsTheOnesNotFound() async throws {
        let model = makeModel()

        await model.read([.file(name: "history.json", data: Data(Self.history.utf8))])

        guard case let .reviewing(review) = model.phase else { Issue.record("Expected a review, got \(model.phase)"); return }
        #expect(review.source == .trakt)
        #expect(Set(review.shows.map(\.show.name)) == ["Severance", "The Bear", "Shrinking"])
        #expect(review.missing.map(\.title) == ["Nobody Knows"])
        #expect(review.episodeCount == 4)
        #expect(review.shows.first { $0.id == 136315 }?.undatedCount == 1)
    }

    @Test func savingAddsTheReviewedEpisodesUndatedOnesMarkedAndRefreshesTheLibrary() async throws {
        var refreshes = 0
        let model = makeModel { refreshes += 1 }
        await model.read([.file(name: "history.json", data: Data(Self.history.utf8))])
        let review = try #require(model.review)

        await model.save()

        #expect(model.phase == .finished(ImportOutcome(added: 4, shows: review.shows.map(\.show))))
        #expect(refreshes == 1)
        let rows = try #require(watched.imported.first)
        let bear = try #require(rows.first { $0.showID == 136315 })
        #expect(bear.watchedAtUnknown)
        #expect(bear.watchedAt == EpisodeWatched.unknownDate)
        #expect(bear.showTotalEpisodes == 28)
        let pilot = try #require(rows.first { $0.showID == 95396 && $0.episodeNumber == 1 })
        #expect(!pilot.watchedAtUnknown)
        #expect(pilot.watchedAt == Date(timeIntervalSince1970: 1_740_945_600))
        #expect(pilot.runtimeMinutes == 55)
        #expect(rows.allSatisfy { $0.userID == userID })
    }

    @Test func aFailedSaveKeepsTheReviewSoItCanBeTriedAgain() async throws {
        let model = makeModel()
        await model.read([.file(name: "history.json", data: Data(Self.history.utf8))])
        let offline = URLError(.notConnectedToInternet)
        watched.failure = offline

        await model.save()

        let review = try #require(model.review)
        #expect(model.saveError == DataError.message(for: offline))
        await model.save()
        #expect(watched.imported.isEmpty)
        model.dismissSaveError()
        #expect(model.phase == .reviewing(review))
        #expect(model.saveError == nil)
        watched.failure = nil
        await model.save()
        #expect(model.phase == .finished(ImportOutcome(added: review.episodeCount, shows: review.shows.map(\.show))))
        #expect(model.review == nil)
        model.dismissSaveError()
        #expect(model.phase == .finished(ImportOutcome(added: review.episodeCount, shows: review.shows.map(\.show))))
    }

    @Test func filesThatCantBeUsedSayWhyAndStartOverGoesBackToChoosing() async {
        let model = makeModel()

        await model.read([.text("  ")])
        #expect(model.phase == .unreadable(.unrecognizedFile))

        let unknown = #"[{"type":"episode","episode":{"season":1,"number":1},"show":{"title":"Nobody Knows","ids":{}}}]"#
        await model.read([.file(name: "trakt.json", data: Data(unknown.utf8))])
        #expect(model.review?.missing.map(\.title) == ["Nobody Knows"])
        #expect(model.review?.isReady == false)

        await model.read([.text("Nobody Knows This Either")])
        #expect(model.phase == .unreadable(.noEpisodes))

        await model.save()
        #expect(model.phase == .unreadable(.noEpisodes))
        model.startOver()
        #expect(model.phase == .choosing)
    }

    @Test func showsThatMatchTheSameTmdbShowAreReviewedAsOne() async throws {
        let model = makeModel()
        let twice = """
        [{"type":"episode","watched_at":"2025-03-02T20:00:00Z","episode":{"season":1,"number":1},
          "show":{"title":"Severance","ids":{"tmdb":95396}}},
         {"type":"episode","watched_at":"2025-03-02T20:00:00Z","episode":{"season":1,"number":2},
          "show":{"title":"Severance (2022)","ids":{"tmdb":95396}}}]
        """

        await model.read([.file(name: "trakt.json", data: Data(twice.utf8))])

        guard case let .reviewing(review) = model.phase else { Issue.record("Expected a review"); return }
        #expect(review.shows.count == 1)
        #expect(review.shows.first?.episodes.count == 2)
    }

    @Test func aHistoryTMDBCantBeAskedAboutSaysSoRatherThanThatNothingWasFound() async {
        let model = makeModel()
        tmdb.configure { $0.thrown = URLError(.notConnectedToInternet) }

        await model.read([.file(name: "history.json", data: Data(Self.history.utf8))])

        #expect(model.phase == .unreadable(.couldNotReach))
        #expect(Set([ImportError.couldNotReach, .noEpisodes, .unrecognizedFile].map(\.message)).count == 3)
    }

    @Test func anotherShowThatCantBeLoadedSaysSoAndLeavesTheReviewAlone() async throws {
        let model = makeModel()
        await model.read([.file(name: "history.json", data: Data(Self.history.utf8))])
        let review = try #require(model.review)
        tmdb.configure { $0.thrown = URLError(.notConnectedToInternet) }

        await model.choose(ShowRef(id: 1, name: "Shrinking Violets", posterPath: nil), for: try #require(review.shows.first))

        #expect(model.review == review)
        #expect(model.problem != nil)
    }
}
