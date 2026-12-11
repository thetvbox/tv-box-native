import AppIntents
import Foundation
import TVBoxData
import TVBoxIntents

/// Offers the open show on the member's other devices through Handoff, and tells Siri and Apple Intelligence which show is on screen.
enum ShowHandoff {
    static let activityType = "com.thetvbox.ios.show"
    private static let idKey = "showID"
    private static let nameKey = "name"
    private static let posterKey = "posterPath"

    static func describe(_ route: ShowRoute, in activity: NSUserActivity) {
        activity.title = route.name
        activity.webpageURL = WebLink.show(route.id)
        activity.isEligibleForHandoff = true
        activity.userInfo = [idKey: route.id, nameKey: route.name, posterKey: route.posterPath ?? ""]
        // Telling Siri which show is on screen arrived in iOS 18.2; Handoff works without it.
        if #available(iOS 18.2, *) {
            activity.appEntityIdentifier = EntityIdentifier(for: ShowEntity.self, identifier: route.id)
        }
    }

    /// The show another device was on, or nil when the activity isn't one of ours.
    static func route(from activity: NSUserActivity) -> ShowRoute? {
        guard let id = activity.userInfo?[idKey] as? Int, let name = activity.userInfo?[nameKey] as? String else { return nil }
        let poster = activity.userInfo?[posterKey] as? String
        return ShowRoute(id: id, name: name, posterPath: poster?.isEmpty == false ? poster : nil)
    }
}
