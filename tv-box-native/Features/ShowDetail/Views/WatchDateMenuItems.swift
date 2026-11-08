import SwiftUI
import TVBoxShowDetail

/// The choices for when something was watched: today, a day picked on a calendar, or a day nobody remembers.
struct WatchDateMenuItems: View {
    var allowsUnknown = true
    let onPick: (WatchDate) -> Void
    let onChooseDate: () -> Void

    var body: some View {
        Button("Today", systemImage: ShowDetailViewConstants.Symbol.watched) { onPick(.now) }
        Button("On a Date…", systemImage: ShowDetailViewConstants.Symbol.calendar, action: onChooseDate)
        if allowsUnknown {
            Button("Date Unknown", systemImage: ShowDetailViewConstants.Symbol.unknownDate) { onPick(.unknown) }
        }
    }
}
