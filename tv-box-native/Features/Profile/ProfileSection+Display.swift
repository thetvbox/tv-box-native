import SwiftUI
import TVBoxProfile

extension ProfileSection {
    /// The section's title on its row and its page.
    var title: LocalizedStringKey {
        switch self {
        case .diary: "Diary"
        case .history: "Finished"
        case .watchlist: "Watchlist"
        case .dropped: "Dropped"
        case .lists: "Lists"
        }
    }

    /// The section's name in lowercase for its accessibility identifiers, such as "finished".
    var name: String {
        switch self {
        case .diary: "diary"
        case .history: "finished"
        case .watchlist: "watchlist"
        case .dropped: "dropped"
        case .lists: "lists"
        }
    }

    /// The SF Symbol on the section's row, like a setting's icon.
    var symbol: String {
        switch self {
        case .diary: ProfileViewConstants.Symbol.diary
        case .history: ProfileViewConstants.Symbol.finished
        case .watchlist: ProfileViewConstants.Symbol.watchlist
        case .dropped: ProfileViewConstants.Symbol.dropped
        case .lists: ProfileViewConstants.Symbol.lists
        }
    }

    /// The colour behind the section's symbol, so each row is known at a glance as in Settings.
    var tint: Color {
        switch self {
        case .diary: .orange
        case .history: .green
        case .watchlist: .blue
        case .dropped: .red
        case .lists: .indigo
        }
    }
}
