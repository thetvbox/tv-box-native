import SwiftUI
import TVBoxProfile

/// One line of Watch Time's comparisons: what it is, how long one takes, its SF Symbol, and how it reads for a count.
nonisolated struct WatchTimeLine: Sendable {
    let activity: WatchTimeActivity
    let symbol: String
    let text: @Sendable (Int) -> Text

    init(_ name: String, minutes: Int, symbol: String, text: @escaping @Sendable (Int) -> Text) {
        activity = WatchTimeActivity(name: name, minutes: minutes)
        self.symbol = symbol
        self.text = text
    }
}

/// About how many minutes one of each thing takes.
nonisolated private enum ActivityMinutes {
    /// The International Space Station goes around about every hour and a half.
    static let orbit = 93
    static let spacewalk = 390
    /// From launch to lunar orbit, as Apollo 11 flew it.
    static let moonTrip = 4_560
    /// Noon to noon.
    static let dayOnMars = 1_480
    static let dayOnJupiter = 596
    /// Nonstop, gate to gate.
    static let flightToTokyo = 840
    static let flightToParis = 440
    static let flightToLondon = 415
    /// Behind the wheel the whole way.
    static let coastToCoastDrive = 2_460
    /// The California Zephyr's timetable.
    static let trainAcrossAmerica = 3_080
    /// Seven nights.
    static let atlanticCrossing = 10_080
    static let trailRide = 120
    /// The usual seven days.
    static let kilimanjaroClimb = 10_080
    static let grandCanyonHike = 720
    static let soccerMatch = 90
    static let footballGame = 190
    static let baseballGame = 157
    static let cricketMatch = 480
    static let formulaOneRace = 95
    /// Twelve rounds of three minutes, and the breaks between them.
    static let titleFight = 47
    /// An ordinary runner's pace rather than a champion's.
    static let marathon = 270
    static let ironman = 765
    /// About what most who make it across take.
    static let channelSwim = 780
    static let chessGame = 240
    static let dayAtTheOffice = 480
    static let therapySession = 50
    static let hospitalShift = 720
    static let policeShift = 600
    static let dayInCourt = 420
    static let dinnerService = 300
    static let schoolDay = 400
    static let lecture = 50
    static let hamlet = 240
    static let ringCycle = 900
    static let ninthSymphony = 70
    /// An unabridged audiobook.
    static let warAndPeace = 3_660
    static let pianoLesson = 30
    static let dungeonsNight = 240
    static let escapeRoom = 60
    static let nightOfSleep = 480
    static let powerNap = 20
    static let yogaClass = 60
    static let weddingReception = 300
    static let thanksgivingTurkey = 240
    static let brisket = 720
    static let sourdough = 1_440
}

/// Everything Watch Time can compare hours with; the app does the sums, so the numbers are always right.
nonisolated enum WatchTimeLines {
    static let all = space + journeys + sports + workdays + culture + home
    static let activities = all.map(\.activity)
    /// What Apple Intelligence chooses from.
    static let names = activities.map(\.name)

    static func line(named name: String) -> WatchTimeLine? {
        all.first { $0.activity.name == name }
    }

    /// Around the Earth and past it.
    private static let space = [
        WatchTimeLine("laps of the Earth on the Space Station", minutes: ActivityMinutes.orbit, symbol: "globe.americas.fill") {
            Text("Long enough for ^[\($0) lap](inflect: true) of the Earth on the Space Station")
        },
        WatchTimeLine("spacewalks", minutes: ActivityMinutes.spacewalk, symbol: "globe.europe.africa.fill") {
            Text("Long enough for ^[\($0) spacewalk](inflect: true)")
        },
        WatchTimeLine("trips to the Moon", minutes: ActivityMinutes.moonTrip, symbol: "moon.stars.fill") {
            Text("Long enough for ^[\($0) trip](inflect: true) to the Moon at Apollo's pace")
        },
        WatchTimeLine("days on Mars", minutes: ActivityMinutes.dayOnMars, symbol: "sunrise.fill") {
            Text("As long as ^[\($0) day](inflect: true) on Mars")
        },
        WatchTimeLine("days on Jupiter", minutes: ActivityMinutes.dayOnJupiter, symbol: "sun.max.fill") {
            Text("As long as ^[\($0) day](inflect: true) on Jupiter")
        }
    ]

    /// Getting somewhere, by air, road, rail, sea, or foot.
    private static let journeys = [
        WatchTimeLine("flights from New York to Tokyo", minutes: ActivityMinutes.flightToTokyo, symbol: "airplane") {
            Text("Long enough for ^[\($0) flight](inflect: true) from New York to Tokyo")
        },
        WatchTimeLine("flights from New York to Paris", minutes: ActivityMinutes.flightToParis, symbol: "airplane") {
            Text("Long enough for ^[\($0) flight](inflect: true) from New York to Paris")
        },
        WatchTimeLine("flights from New York to London", minutes: ActivityMinutes.flightToLondon, symbol: "airplane") {
            Text("Long enough for ^[\($0) flight](inflect: true) from New York to London")
        },
        WatchTimeLine("coast-to-coast road trips", minutes: ActivityMinutes.coastToCoastDrive, symbol: "car.fill") {
            Text("Long enough for ^[\($0) drive](inflect: true) from New York to Los Angeles")
        },
        WatchTimeLine("train rides across America", minutes: ActivityMinutes.trainAcrossAmerica, symbol: "tram.fill") {
            Text("Long enough for ^[\($0) train ride](inflect: true) from Chicago to San Francisco")
        },
        WatchTimeLine("ocean liner crossings", minutes: ActivityMinutes.atlanticCrossing, symbol: "ferry.fill") {
            Text("Long enough for ^[\($0) ocean liner crossing](inflect: true) of the Atlantic")
        },
        WatchTimeLine("horseback rides on a ranch", minutes: ActivityMinutes.trailRide, symbol: "figure.equestrian.sports") {
            Text("Long enough for ^[\($0) trail ride](inflect: true) on horseback")
        },
        WatchTimeLine("climbs of Kilimanjaro", minutes: ActivityMinutes.kilimanjaroClimb, symbol: "mountain.2.fill") {
            Text("Long enough for ^[\($0) climb](inflect: true) of Kilimanjaro")
        },
        WatchTimeLine("Grand Canyon hikes", minutes: ActivityMinutes.grandCanyonHike, symbol: "figure.hiking") {
            Text("Long enough for ^[\($0) hike](inflect: true) across the Grand Canyon")
        }
    ]

    /// Games to watch and races to finish.
    private static let sports = [
        WatchTimeLine("soccer matches", minutes: ActivityMinutes.soccerMatch, symbol: "soccerball") {
            Text("Long enough for ^[\($0) soccer match](inflect: true)")
        },
        WatchTimeLine("football games", minutes: ActivityMinutes.footballGame, symbol: "football.fill") {
            Text("Long enough for ^[\($0) football game](inflect: true)")
        },
        WatchTimeLine("baseball games", minutes: ActivityMinutes.baseballGame, symbol: "baseball.fill") {
            Text("Long enough for ^[\($0) baseball game](inflect: true)")
        },
        WatchTimeLine("one-day cricket matches", minutes: ActivityMinutes.cricketMatch, symbol: "cricket.ball.fill") {
            Text("Long enough for ^[\($0) one-day cricket match](inflect: true)")
        },
        WatchTimeLine("Formula 1 races", minutes: ActivityMinutes.formulaOneRace, symbol: "flag.checkered") {
            Text("Long enough for ^[\($0) Formula 1 race](inflect: true)")
        },
        WatchTimeLine("boxing title fights", minutes: ActivityMinutes.titleFight, symbol: "figure.boxing") {
            Text("Long enough for ^[\($0) twelve-round title fight](inflect: true)")
        },
        WatchTimeLine("marathons", minutes: ActivityMinutes.marathon, symbol: "figure.run") {
            Text("Long enough to run ^[\($0) marathon](inflect: true)")
        },
        WatchTimeLine("Ironman triathlons", minutes: ActivityMinutes.ironman, symbol: "figure.outdoor.cycle") {
            Text("Long enough to finish ^[\($0) Ironman triathlon](inflect: true)")
        },
        WatchTimeLine("swims across the English Channel", minutes: ActivityMinutes.channelSwim, symbol: "figure.open.water.swim") {
            Text("Long enough for ^[\($0) swim](inflect: true) across the English Channel")
        },
        WatchTimeLine("chess games", minutes: ActivityMinutes.chessGame, symbol: "crown.fill") {
            Text("Long enough for ^[\($0) grandmaster chess game](inflect: true)")
        }
    ]

    /// What the people in shows do all day.
    private static let workdays = [
        WatchTimeLine("days at the office", minutes: ActivityMinutes.dayAtTheOffice, symbol: "building.2.fill") {
            Text("As long as ^[\($0) day](inflect: true) at the office")
        },
        WatchTimeLine("therapy sessions", minutes: ActivityMinutes.therapySession, symbol: "sofa.fill") {
            Text("Long enough for ^[\($0) therapy session](inflect: true)")
        },
        WatchTimeLine("hospital shifts", minutes: ActivityMinutes.hospitalShift, symbol: "stethoscope") {
            Text("As long as ^[\($0) hospital shift](inflect: true)")
        },
        WatchTimeLine("shifts at a police precinct", minutes: ActivityMinutes.policeShift, symbol: "light.beacon.max.fill") {
            Text("As long as ^[\($0) police shift](inflect: true) on patrol")
        },
        WatchTimeLine("days in court", minutes: ActivityMinutes.dayInCourt, symbol: "building.columns.fill") {
            Text("As long as ^[\($0) day](inflect: true) in court")
        },
        WatchTimeLine("dinner services in a restaurant kitchen", minutes: ActivityMinutes.dinnerService, symbol: "fork.knife") {
            Text("As long as ^[\($0) dinner service](inflect: true) in a restaurant kitchen")
        },
        WatchTimeLine("school days", minutes: ActivityMinutes.schoolDay, symbol: "backpack.fill") {
            Text("As long as ^[\($0) school day](inflect: true)")
        },
        WatchTimeLine("college lectures", minutes: ActivityMinutes.lecture, symbol: "graduationcap.fill") {
            Text("Long enough for ^[\($0) college lecture](inflect: true)")
        }
    ]

    /// Things to hear, read, play, and work out.
    private static let culture = [
        WatchTimeLine("performances of Hamlet", minutes: ActivityMinutes.hamlet, symbol: "theatermasks.fill") {
            Text("Long enough for ^[\($0) performance](inflect: true) of Hamlet, uncut")
        },
        WatchTimeLine("Wagner's Ring cycle", minutes: ActivityMinutes.ringCycle, symbol: "music.mic") {
            Text("Long enough for ^[\($0) performance](inflect: true) of Wagner's whole Ring")
        },
        WatchTimeLine("Beethoven's Ninth Symphony", minutes: ActivityMinutes.ninthSymphony, symbol: "music.quarternote.3") {
            Text("Long enough for ^[\($0) performance](inflect: true) of Beethoven's Ninth")
        },
        WatchTimeLine("War and Peace read aloud", minutes: ActivityMinutes.warAndPeace, symbol: "book.fill") {
            Text("Long enough for ^[\($0) reading](inflect: true) of War and Peace aloud")
        },
        WatchTimeLine("piano lessons", minutes: ActivityMinutes.pianoLesson, symbol: "pianokeys") {
            Text("Long enough for ^[\($0) piano lesson](inflect: true)")
        },
        WatchTimeLine("sessions of Dungeons & Dragons", minutes: ActivityMinutes.dungeonsNight, symbol: "dice.fill") {
            Text("Long enough for ^[\($0) night](inflect: true) of Dungeons & Dragons")
        },
        WatchTimeLine("mysteries solved in an escape room", minutes: ActivityMinutes.escapeRoom, symbol: "key.fill") {
            Text("Long enough to get out of ^[\($0) escape room](inflect: true)")
        }
    ]

    /// What fills a day or a weekend at home.
    private static let home = [
        WatchTimeLine("full nights of sleep", minutes: ActivityMinutes.nightOfSleep, symbol: "bed.double.fill") {
            Text("As long as ^[\($0) full night](inflect: true) of sleep")
        },
        WatchTimeLine("power naps", minutes: ActivityMinutes.powerNap, symbol: "zzz") {
            Text("Long enough for ^[\($0) power nap](inflect: true)")
        },
        WatchTimeLine("yoga classes", minutes: ActivityMinutes.yogaClass, symbol: "figure.yoga") {
            Text("Long enough for ^[\($0) yoga class](inflect: true)")
        },
        WatchTimeLine("wedding receptions", minutes: ActivityMinutes.weddingReception, symbol: "party.popper.fill") {
            Text("Long enough for ^[\($0) wedding reception](inflect: true)")
        },
        WatchTimeLine("roast turkeys", minutes: ActivityMinutes.thanksgivingTurkey, symbol: "oven.fill") {
            Text("Long enough to roast ^[\($0) Thanksgiving turkey](inflect: true)")
        },
        WatchTimeLine("smoked briskets", minutes: ActivityMinutes.brisket, symbol: "flame.fill") {
            Text("Long enough to smoke ^[\($0) brisket](inflect: true)")
        },
        WatchTimeLine("loaves of sourdough", minutes: ActivityMinutes.sourdough, symbol: "oven.fill") {
            Text("Long enough to make ^[\($0) loaf](inflect: true) of sourdough from scratch")
        }
    ]
}
