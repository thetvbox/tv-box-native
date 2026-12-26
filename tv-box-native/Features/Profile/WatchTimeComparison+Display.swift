import SwiftUI
import TVBoxProfile

extension WatchTimeComparison {
    /// "Long enough for 9 flights from New York to Tokyo".
    var text: Text {
        switch kind {
        case .orbits: Text("Long enough for ^[\(count) lap](inflect: true) of the Earth on the Space Station")
        case .flights: Text("Long enough for ^[\(count) flight](inflect: true) from New York to Tokyo")
        case .movies: Text("Long enough for ^[\(count) movie](inflect: true) back to back")
        case .matches: Text("Long enough for ^[\(count) soccer match](inflect: true)")
        case .marathons: Text("Long enough to run ^[\(count) marathon](inflect: true)")
        case .moonTrips: Text("Long enough for ^[\(count) trip](inflect: true) to the Moon at Apollo's pace")
        case .roadTrips: Text("Long enough for ^[\(count) drive](inflect: true) from New York to Los Angeles")
        case .nights: Text("As long as ^[\(count) full night](inflect: true) of sleep")
        }
    }
}

extension WatchTimeComparison.Kind {
    /// The SF Symbol beside the comparison.
    var symbol: String {
        switch self {
        case .orbits: ProfileViewConstants.Symbol.orbits
        case .flights: ProfileViewConstants.Symbol.flights
        case .movies: ProfileViewConstants.Symbol.movies
        case .matches: ProfileViewConstants.Symbol.matches
        case .marathons: ProfileViewConstants.Symbol.marathons
        case .moonTrips: ProfileViewConstants.Symbol.moonTrips
        case .roadTrips: ProfileViewConstants.Symbol.roadTrips
        case .nights: ProfileViewConstants.Symbol.nights
        }
    }
}
