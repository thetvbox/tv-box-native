import TVBoxHome
import UIKit

extension Greeting {
    /// The large title: the fullest greeting that fits the bar, from "Good Morning, Ada" down to the part of the day alone.
    func title(name: String, fitting width: CGFloat) -> String {
        [full(name), short(name), String(localized: "Hi, \(name)")].first { Self.barWidth(of: $0) <= width } ?? title
    }

    /// The part of the day alone, for the largest text sizes and the longest names.
    var title: String {
        switch self {
        case .lateNight: String(localized: "Still Up?")
        case .morning: String(localized: "Good Morning")
        case .afternoon: String(localized: "Good Afternoon")
        case .evening: String(localized: "Good Evening")
        }
    }

    private func full(_ name: String) -> String {
        switch self {
        case .lateNight: String(localized: "Still Up, \(name)?")
        case .morning: String(localized: "Good Morning, \(name)")
        case .afternoon: String(localized: "Good Afternoon, \(name)")
        case .evening: String(localized: "Good Evening, \(name)")
        }
    }

    private func short(_ name: String) -> String {
        switch self {
        case .lateNight: String(localized: "Up Late, \(name)?")
        case .morning: String(localized: "Morning, \(name)")
        case .afternoon: String(localized: "Afternoon, \(name)")
        case .evening: String(localized: "Evening, \(name)")
        }
    }

    /// How wide the system draws a large title, which it cuts short rather than wrapping.
    private static func barWidth(of title: String) -> CGFloat {
        let size = UIFont.preferredFont(forTextStyle: .largeTitle).pointSize
        return (title as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: size, weight: .bold)]).width
    }
}
