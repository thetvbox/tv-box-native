import SwiftUI
import TVBoxProfile

extension ProfileSection {
    /// The section's name on its chip.
    var title: LocalizedStringKey {
        switch self {
        case .diary: "Diary"
        case .history: "History"
        case .watchlist: "Watchlist"
        case .dropped: "Dropped"
        case .lists: "Lists"
        }
    }
}
