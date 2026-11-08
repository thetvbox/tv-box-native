import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The watchlist; swipe a show away to take it off, with an undo.
struct WatchlistSection: View {
    let model: ProfileModel

    var body: some View {
        Section {
            if model.watchlist.isEmpty {
                ContentUnavailableView(
                    "Nothing Saved for Later",
                    systemImage: ProfileViewConstants.Symbol.watchlistEmpty,
                    description: Text("Add a show to your watchlist from its page.")
                )
            }
            ForEach(model.watchlist) { item in
                NavigationLink(value: ProfileRoute.show(ShowRoute(item))) {
                    ShowRow(
                        name: item.showName,
                        posterPath: item.showPosterPath,
                        detail: Text("Added \(item.addedAt, format: .dateTime.month(.abbreviated).day().year())")
                    )
                }
                .swipeActions {
                    Button("Remove", systemImage: ProfileViewConstants.Symbol.remove, role: .destructive) {
                        Task { await model.removeFromWatchlist(showID: item.showID, name: item.showName) }
                    }
                }
            }
        }
    }
}

/// Dropped shows; swipe one to pick it back up, with an undo.
struct DroppedSection: View {
    let model: ProfileModel

    var body: some View {
        Section {
            if model.dropped.isEmpty {
                ContentUnavailableView(
                    "Nothing Dropped",
                    systemImage: ProfileViewConstants.Symbol.droppedEmpty,
                    description: Text("Shows you stop watching land here, ready to pick back up.")
                )
            }
            ForEach(model.dropped) { item in
                NavigationLink(value: ProfileRoute.show(ShowRoute(id: item.showID, name: item.showName, posterPath: item.showPosterPath))) {
                    ShowRow(
                        name: item.showName,
                        posterPath: item.showPosterPath,
                        detail: Text("Dropped \(item.droppedAt, format: .dateTime.month(.abbreviated).day().year())")
                    )
                }
                .swipeActions {
                    Button("Pick Back Up", systemImage: ProfileViewConstants.Symbol.pickUp) {
                        Task { await model.resume(showID: item.showID, name: item.showName) }
                    }
                    .tint(Palette.prominentFill)
                }
            }
        }
    }
}

/// The member's lists with how many shows each holds, and a way to start a new one.
struct ListsSection: View {
    let model: ProfileModel
    let onNewList: () -> Void

    var body: some View {
        Section {
            Button("New List", systemImage: ProfileViewConstants.Symbol.newList, action: onNewList)
                .accessibilityIdentifier(AccessibilityID.Profile.newList)
            if model.lists.isEmpty {
                ContentUnavailableView(
                    "No Lists Yet",
                    systemImage: ProfileViewConstants.Symbol.listsEmpty,
                    description: Text("Group shows any way you like, such as comfort shows or ones to watch together.")
                )
            }
            ForEach(model.lists, id: \.list.id) { summary in
                LabeledContent(summary.list.name) {
                    Text("^[\(summary.itemCount) show](inflect: true)")
                }
            }
        }
    }
}
