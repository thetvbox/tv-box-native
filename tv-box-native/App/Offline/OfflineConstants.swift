import Foundation
import TVBoxCore
import TVBoxData

/// Names and fixed answers of the offline data UI tests run against.
nonisolated enum OfflineConstants {
    static let catalogName = "OfflineCatalog"
    static let catalogExtension = "json"
    static let imdbRating = 8.7
    static let rottenTomatoesScore = 97
    /// Slow Horses, whose Rotten Tomatoes page is known but not its score, like most shows.
    static let unscoredIMDbID = "tt5875444"
    static let rottenTomatoesPage = URL(string: "https://www.rottentomatoes.com/tv/slow_horses")
    static let region = "US"
    /// What a UI test adds to the name of a browse to make a genre's fail, rather than a service's.
    static let browseFault = "Browse"
    static let genreFault = "Genre"
    static let hoursPerDay = 24.0
    static let secondsPerHour: TimeInterval = 3_600
    static let secondsPerMinute: TimeInterval = 60
    static let localPushDelay: TimeInterval = 4
    static var keepsMotion: Bool { ProcessInfo.processInfo.arguments.contains(UITestArgument.motion) }
    static var keepsTransitions: Bool { ProcessInfo.processInfo.arguments.contains(UITestArgument.transitions) }
    static let askedGenre = "Drama"
    /// What Watch Time compares every show with in UI tests that turn Apple Intelligence on.
    static let matchedActivity = "therapy sessions"
    /// The key of `-uitest-camera`, followed by the bundled picture Search's camera sees.
    static let cameraKey = "uitest-camera"
    /// A search with this word can't be understood.
    static let unclearWord = "zzz"
    /// A search with this word asks for every genre at once, which no show is.
    static let everyGenreWord = "everything"
    /// A search with this word describes these shows.
    static let describedWord = "elevator"
    static let describedShows = ["Severance", "A Show Nobody Made"]
    /// How long the stand-in takes to read a search, so its progress shows.
    static let askSeconds = 1.5
    static let askDelay = Duration.seconds(askSeconds)
    static var usesLiveCatalog: Bool { ProcessInfo.processInfo.arguments.contains(UITestArgument.liveCatalog) }
    /// The poster a seeded row carries in that mode, which the screenshots' artwork loader turns into the show's real one.
    static let tourPosterPrefix = "tour-poster-"
    /// A 2 by 3 pixel indigo PNG, the poster every offline image address answers with.
    static let posterPNG = "iVBORw0KGgoAAAANSUhEUgAAAAIAAAADCAIAAAA2iEnWAAAAFElEQVR42mOMCLvGwMDAxMDAgKAAHKIBimXoskUAAAAASUVORK5CYII="
    /// A 16 by 9 pixel blue-to-violet PNG, the still every offline episode address answers with.
    static let stillPNG = "iVBORw0KGgoAAAANSUhEUgAAABAAAAAJCAIAAAC0SDtlAAAAXUlEQVR42o2PUQ7AIAhDab2PR9qJdma6D7eADhOTfgA+bEG/brpR"
        + "aA4KTeAoUhtDgXCjEHJUrb1y456zxKWniZMhuJhD60L10y7eGZfi1b6fLX7xeHRotp1uWE0KPQ+rkRIqMjNkAAAAAElFTkSuQmCC"
    static let stillPathPrefix = "/offline-still"
    /// Black bars on a clear background, standing in for a show's title art.
    static let logoPNG = "iVBORw0KGgoAAAANSUhEUgAAADAAAAAMCAQAAACOs/baAAAAI0lEQVR42mNgoDFgZPiPxmdgYKCmGBOtfTBqwagFoxbQAQAAN4kFFGEI20YAAAAA"
        + "SUVORK5CYII="
    static let logoPath = "/offline-logo.png"
    static let logoAspectRatio = 4.0
    /// TVmaze's episodes per season where the streamer splits TMDB's seasons: Slow Horses' first season as two of three.
    static let streamerSeasonSizes = ["tt5875444": Array(repeating: slowHorsesPartSize, count: slowHorsesParts)]
    static let slowHorsesPartSize = 3
    static let slowHorsesParts = 2
    static let catchUpDrafts = [
        "Mark leads a team",
        "Mark leads a team whose work memories are split from their lives outside.",
        "Mark leads a team whose work memories are split from their lives outside. Helly wants out, and the team has started asking why."
    ]

    /// The offline streaming guide's links and how soon its leaving show goes.
    enum Guide {
        static let daysUntilLeaving = 5
        static let severanceLink = "https://tv.apple.com/us/show/severance/umc.cmc.1srk2goyh2q2zdxcx605w8vtx"
        static let bearLink = "https://www.hulu.com/series/the-bear-05eb6a8e-90ed-4947-8c0b-e6536cbddd5f"
        static let fallbackLink = URL(filePath: "/")
    }

    /// BritBox, the one service with nothing new on it.
    static let quietServiceID = 151

    /// The shows the `watching` scenario starts partway through, rates, or saves for later.
    enum Watching {
        static let bear = 136_315
        static let shogun = 126_308
        static let severance = 95_396
        static let slowHorses = 95_480
        /// New shows nobody tracks yet, for Picks for You.
        static let nightFerry = 990_301
        static let coldOrbit = 990_304
        static let harborLights = 990_303
        static let andor = 83_867
        static let bearEpisodesWatched = 3
        static let bearTotalEpisodes = 8
        static let shogunTotalEpisodes = 10
        static let severanceSeasonOneEpisodes = 9
        static let severanceSecondSeason = 2
        static let severanceSeasonTwoAired = 9
        static let severanceTotalEpisodes = 19
        static let bearDaysAgo = 1
        static let shogunDaysAgo = 3
        static let severanceDaysAgo = 5
        static let bearRuntimeMinutes = 30
        static let severanceRuntimeMinutes = 50
        static let watchlistDaysAgo = 7
        static let severanceRating = 5.0
        static let andorRating = 4.5
    }

    /// What `-uitest-airing` adds to `watching`: shows waiting on a dated episode and an undated one, and one announced with none.
    enum Airing {
        static let lighthouseKeepers = 990_100
        static let longWinter = 990_101
        static let saltMarsh = 990_102
        /// Watched in its first season while its second comes out: TMDB has the finale today, and TVmaze has it tomorrow, where it belongs.
        static let secondFairway = 990_104
        static let secondFairwayIMDbID = "tt0990104"
        static let secondFairwayFinale = EpisodeKey(season: secondFairwaySeason, episode: secondFairwayLast)
        private static let secondFairwaySeason = 2
        private static let secondFairwayLast = 2
        static let secondFairwayEpisodes = 5
        static let secondFairwayHoursAgo = 0.5
        static let saltMarshEpisodes = 2
        static let saltMarshHoursAgo = 3.0
        static let lighthouseEpisodes = 4
        static let lighthouseWatched = 2
        static let lighthouseHoursAgo = 2.0
        static let longWinterHoursAgo = 1.0
    }

    /// What `-uitest-watch-years` adds to the `watching` scenario: an earlier year's episodes and a long show logged without dates.
    enum WatchYears {
        static let earlierShow = 990_201
        static let undatedShow = 990_202
        static let earlierDaysAgo = 400
        static let earlierEpisodes = 2
        static let earlierRuntimeMinutes = 50
        static let undatedEpisodes = 60
        static let undatedRuntimeMinutes = 50
    }

    /// What `-uitest-full-year` adds for the App Store's screenshots: real shows, finished one after another through the year.
    enum FullYear {
        /// Each line a show's TMDB ID, name, episodes, minutes an episode, and how many days ago it was finished.
        static let file = "OfflineFullYear"
        static let fileExtension = "csv"
    }

    /// What `-uitest-airing-now` adds: real shows with an episode on the way when the screenshots are taken.
    enum AiringNow {
        /// Each line a show's TMDB ID, name, episodes so far, a season, and how many of its episodes were watched.
        static let file = "OfflineAiringNow"
        static let fileExtension = "csv"
        /// Long enough ago to come after the shows Home leads with.
        static let hoursAgo = 200.0
    }

    /// The day Profile is drawn for, moved by `-uitest-today 2026-06-15` to test Year in Review in and out of its season.
    static var today: Date {
        guard let day = UserDefaults.standard.string(forKey: todayKey) else { return .now }
        return (try? Date(day, strategy: .iso8601.year().month().day())) ?? .now
    }

    private static let todayKey = "uitest-today"

    /// What the Files picker hands Import in UI tests, which can't answer the system's sheet.
    enum ImportFile {
        /// The launch argument's name, as in `-uitest-import-file OfflineImportHistory.csv`.
        static let key = "uitest-import-file"
        static let pastedText = "Shogun S1E1-2\nSlow Horse S1E1"
        static let screenshot = "OfflineImportScreenshot.png"
    }

    /// What `-uitest-recap` adds to the `watching` scenario so Year in Review has a finished show, hours, and an earlier year.
    enum Recap {
        static let firstEpisodeDaysAgo = 60
        static let secondEpisodeDaysAgo = 45
        static let thirdEpisodeDaysAgo = 30
        static let finaleDaysAgo = 2
        static let andorDaysAgo = [firstEpisodeDaysAgo, secondEpisodeDaysAgo, thirdEpisodeDaysAgo, finaleDaysAgo]
        static let andorRuntimeMinutes = 45
        static let rewatchDaysAgo = 400
        static let specials = 10
        static let firstSpecialID = 990_000
        static let specialRuntimeMinutes = 60
    }

    /// What `-uitest-heavy` adds to `watching`: Ada with 200 finished shows of 50 episodes, mostly undated and rated.
    enum Heavy {
        static let inProgressShows = 40
        static let firstInProgressID = 990_900
        static let watchedOfEach = 3
        static let modelShow = "95396"
        static let shows = 200
        static let episodesPerShow = 50
        static let ratedShows = 170
        /// One episode in this many has a date; the rest were marked watched on a day nobody remembers.
        static let datedEvery = 80
        static let firstShowID = 980_000
        static let rating = 4.0
        static let runtimeMinutes = 42
        /// Shows Ada rated in the last hour without watching, so her run fills the top of a long feed.
        static let freshRatings = 7
        static let freshHoursApart = 0.1
    }

    /// The other members of the `watching` scenario's group.
    enum People {
        static var ada: UUID { UUID(uuidString: "00000000-0000-4000-8000-00000000ada0") ?? UUID() }
        static var grace: UUID { UUID(uuidString: "00000000-0000-4000-8000-0000000064ac") ?? UUID() }
        static var linus: UUID { UUID(uuidString: "00000000-0000-4000-8000-0000000011a5") ?? UUID() }
        static var katherine: UUID { UUID(uuidString: "00000000-0000-4000-8000-00000000ca7e") ?? UUID() }
        static let adaUsername = SampleNames.username("ada")
        static let graceUsername = SampleNames.username("grace")
        static let linusUsername = SampleNames.username("linus")
        static let katherineUsername = SampleNames.username("katherine")
        static let followedDaysAgo = 2.0
        static let graceFollowedAdaHoursAgo = 6.0
    }

    /// The week's most watched shows, each watched by a few members fewer than the one before.
    enum Popular {
        static let shows = [
            (id: Watching.severance, name: "Severance"), (id: Watching.bear, name: "The Bear"), (id: Watching.andor, name: "Andor"),
            (id: Watching.slowHorses, name: "Slow Horses"), (id: Watching.shogun, name: "Shōgun")
        ]
        static let most = 24
        static let step = 4
    }

    /// The rating Grace makes while a UI test watches Activity, and how long after Activity starts listening.
    enum Live {
        /// Long enough after launch that the test is already on the Activity tab when it arrives.
        static let arrivalSeconds = 8.0
        static let arrivalDelay = Duration.seconds(arrivalSeconds)
        static let rating = 5.0
    }

    /// What the rest of the `watching` scenario's group has watched and rated, and how long ago.
    enum Group {
        static let andorEpisodes = 12
        static let andorFinishedHoursAgo = 2.0
        static let andorRewatchedHoursAgo = 1.5
        static let andorRating = 3.0
        static let severanceRating = 4.0
        static let severanceRatedHoursAgo = 26.0
        static let severanceSeasonRating = 4.5
        static let severanceSeasonRatedHoursAgo = 30.0
        static let shogunEpisodesWatched = 4
        static let shogunEpisodeNames = ["Anjin", "Servants of Two Masters", "Tomorrow Is Tomorrow", "The Eightfold Fence"]
        static let shogunHoursAgo = 5.0
        static let bearEpisodesWatched = 5
        static let bearHoursAgo = 1.0
        static let severanceStartedHoursAgo = 4.0
        static let slowHorsesRating = 4.5
        static let slowHorsesRatedHoursAgo = 72.0
        /// Someone who joined after the member list loaded, so their rating shows without a name.
        static let newcomer = "00000000-0000-4000-8000-0000000000ae"
        static let newcomerShogunRating = 4.0
        static let newcomerRatedHoursAgo = 50.0
        static let listHoursAgo = 48.0
        static let weekendBingesDescription = "Short seasons for a lazy weekend."
        static let andorSeasonRating = 4.0
        static let andorSeasonRatedHoursAgo = 20.0
    }

    /// What the two friends `-uitest-crowd` adds are partway through.
    enum Crowd {
        static let slowHorsesEpisodes = 6
        static let slowHorsesWatched = 4
        static let slowHorsesHoursAgo = 7.0
        static let severanceWatched = 6
        static let severanceHoursAgo = 9.0
    }
}
