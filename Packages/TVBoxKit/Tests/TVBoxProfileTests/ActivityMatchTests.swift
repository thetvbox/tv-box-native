import Foundation
import Synchronization
import Testing
import TVBoxData
import TVBoxProfile
import TVBoxTestSupport

/// Answers from a list, and remembers which shows it was asked about.
private final class FakeActivityMatcher: ActivityMatcher {
    private let answers: [String: String]
    private let requests = Mutex<[String]>([])

    init(_ answers: [String: String]) {
        self.answers = answers
    }

    var asked: [String] { requests.withLock { $0 } }

    func activity(suiting show: String, overview: String) async -> String? {
        requests.withLock { $0.append(show) }
        return answers[show]
    }
}

@MainActor
struct ActivityMatchTests {
    private let tmdb = FakeTmdbService()
    private let watched = FakeWatchedBackend()
    private let matcher = FakeActivityMatcher(["Shrinking": "therapy sessions", "Severance": "days at the office"])

    private func makeModel(matcher: (any ActivityMatcher)?) -> ProfileModel {
        let shows = ["Severance", "Shrinking", "Lost", "Untold"]
        watched.summaries = shows.enumerated().map { index, name in
            DataFixtures.showSummary(show: index + 1, name: name, watched: index + 1)
        }
        tmdb.configure { answers in
            for (index, name) in shows.enumerated() {
                answers.details[index + 1] = TmdbFixtures.showDetail(
                    id: index + 1, name: name, overview: name == "Untold" ? "" : "What it's about."
                )
            }
        }
        let services = ProfileServices(
            watched: watched, catalog: ShowCatalog(tmdb: tmdb, tvmaze: FakeTvmazeService(), splits: FakeSeasonSplitBackend()),
            streaming: StreamingResolver(tmdb: tmdb, overrides: FakeStreamingOverrideBackend()), region: "US", matcher: matcher
        )
        return ProfileModel(library: UserLibrary(userID: DataFixtures.userID, backends: .fakes(watched: watched)), services: services)
    }

    @Test func eachShowWatchedLongestIsAskedAboutOnceAndItsActivityKept() async {
        let model = makeModel(matcher: matcher)
        await model.load()

        await model.matchActivities()
        await model.matchActivities()

        #expect(model.activityPicks == ["therapy sessions", "days at the office"], "the longest watched first")
        #expect(matcher.asked == ["Lost", "Shrinking", "Severance"], "a show with nothing said about it isn't asked about")
        #expect(model.snapshot.activityMatches == [1: "days at the office", 2: "therapy sessions"])
    }

    @Test func activitiesKeptFromLastLaunchAreNotAskedForAgain() async {
        var kept = LibrarySnapshot()
        kept.activityMatches = [2: "piano lessons"]
        let model = makeModel(matcher: matcher)
        model.restore(kept)
        await model.load()

        await model.matchActivities()

        #expect(model.activityPicks == ["piano lessons", "days at the office"])
        #expect(!matcher.asked.contains("Shrinking"))
    }

    @Test func leavingBeforeAnAnswerAsksAgainNextTime() async {
        let model = makeModel(matcher: matcher)
        await model.load()
        let matching = Task { await model.matchActivities() }
        matching.cancel()
        await matching.value
        #expect(model.activityPicks.isEmpty)

        await model.matchActivities()

        #expect(model.activityPicks.count == 2)
    }

    @Test func withoutAppleIntelligenceNothingIsAsked() async {
        let model = makeModel(matcher: nil)
        await model.load()

        await model.matchActivities()

        #expect(model.activityPicks.isEmpty)
    }
}
