import TVBoxData
import UIKit

/// The invitation a UI test pastes when someone joins.
enum OfflineInvitation {
    private static let friend = "ada"

    /// Leaves nothing copied when nobody was invited, since the simulator keeps what the last test copied.
    static func setPasteboard(isInvited: Bool) {
        guard isInvited else { return UIPasteboard.general.items = [] }
        UIPasteboard.general.string = WebLink.profile(friend).map { "Follow me on TV Box. \($0.absoluteString)" }
    }
}
