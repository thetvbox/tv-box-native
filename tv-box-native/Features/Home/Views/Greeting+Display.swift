import SwiftUI
import TVBoxHome

extension Greeting {
    /// The part of the day alone, for the largest text sizes.
    var title: Text {
        switch self {
        case .lateNight: Text("Still Up?")
        case .morning: Text("Good Morning")
        case .afternoon: Text("Good Afternoon")
        case .evening: Text("Good Evening")
        }
    }

    /// The large title: the part of the day and the member's name.
    func title(name: String) -> Text {
        switch self {
        case .lateNight: Text("Still Up, \(name)?")
        case .morning: Text("Good Morning, \(name)")
        case .afternoon: Text("Good Afternoon, \(name)")
        case .evening: Text("Good Evening, \(name)")
        }
    }
}
