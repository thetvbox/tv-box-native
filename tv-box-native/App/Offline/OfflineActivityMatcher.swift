import Foundation
import TVBoxProfile

/// Matches every show with the same activity, so UI tests with `-uitest-intelligence` know which comparison to look for.
struct OfflineActivityMatcher: ActivityMatcher {
    static var ifAsked: (any ActivityMatcher)? {
        ProcessInfo.processInfo.arguments.contains(UITestArgument.intelligence) ? OfflineActivityMatcher() : nil
    }

    func activity(suiting show: String, overview: String) async -> String? {
        OfflineConstants.matchedActivity
    }
}
