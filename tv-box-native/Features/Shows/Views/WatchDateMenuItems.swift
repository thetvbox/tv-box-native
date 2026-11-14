import SwiftUI
import TVBoxData

/// The choices for when something was watched: today, a day picked on a calendar, or a day nobody remembers.
struct WatchDateMenuItems: View {
    var allowsUnknown = true
    let onPick: (WatchDate) -> Void
    let onChooseDate: () -> Void

    var body: some View {
        Button("Today", systemImage: ShowsViewConstants.Symbol.watched) { onPick(.now) }
        Button("On a Date…", systemImage: ShowsViewConstants.Symbol.calendar, action: onChooseDate)
        if allowsUnknown {
            Button("Date Unknown", systemImage: ShowsViewConstants.Symbol.unknownDate) { onPick(.unknown) }
        }
    }
}

#Preview {
    Menu("Mark Watched") {
        WatchDateMenuItems(onPick: { _ in }, onChooseDate: {})
    }
}
