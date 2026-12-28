import Foundation
import TVBoxHome

extension Greeting {
    /// The part of the day alone, before there's anyone to name.
    var title: String {
        switch self {
        case .lateNight: String(localized: "Still Up?")
        case .morning: String(localized: "Good Morning")
        case .afternoon: String(localized: "Good Afternoon")
        case .evening: String(localized: "Good Evening")
        }
    }

    func title(name: String) -> String {
        switch self {
        case .lateNight: String(localized: "Still Up, \(name)?")
        case .morning: String(localized: "Good Morning, \(name)")
        case .afternoon: String(localized: "Good Afternoon, \(name)")
        case .evening: String(localized: "Good Evening, \(name)")
        }
    }
}
