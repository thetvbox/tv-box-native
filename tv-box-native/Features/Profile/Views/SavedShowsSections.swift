import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The watchlist; on your own profile, swipe a show right to start it or left to take it off, each with an undo.
struct WatchlistSection: View {
    let model: ProfileModel
    let owner: ProfileOwner

    var body: some View {
        Section {
            if model.watchlist.isEmpty {
                EmptyState(
                    "Nothing Saved for Later",
                    systemImage: ProfileViewConstants.Symbol.watchlistEmpty,
                    description: owner.isYou
                        ? Text("Add a show to your watchlist from its page.")
                        : Text("@\(owner.member.username) hasn't saved any shows.")
                )
            }
            ForEach(model.watchlist) { item in
                NavigationLink(value: owner.route(for: ShowRoute(item.show))) {
                    ShowRow(
                        name: item.showName,
                        posterPath: item.showPosterPath,
                        detail: Text("Added \(item.addedAt, format: .dateTime.month(.abbreviated).day().year())"),
                        provider: model.providers[item.showID]
                    )
                }
                .swipeActions(edge: .leading) {
                    if owner.isYou, model.canStart(item.show) {
                        Button("Start Watching", systemImage: ShowsViewConstants.Symbol.start) {
                            Task { await model.startWatching(item.show) }
                        }
                        .tint(Palette.prominentFill)
                    }
                }
                .swipeActions {
                    if owner.isYou {
                        Button("Remove", systemImage: ProfileViewConstants.Symbol.remove, role: .destructive) {
                            Task { await model.removeFromWatchlist(item.show) }
                        }
                    }
                }
            }
        }
    }
}

/// Dropped shows; on your own profile, swipe one to pick it back up, with an undo.
struct DroppedSection: View {
    let model: ProfileModel
    let owner: ProfileOwner

    var body: some View {
        Section {
            if model.dropped.isEmpty {
                EmptyState(
                    "Nothing Dropped",
                    systemImage: ProfileViewConstants.Symbol.droppedEmpty,
                    description: owner.isYou
                        ? Text("Shows you stop watching land here, ready to pick back up.")
                        : Text("@\(owner.member.username) hasn't dropped any shows.")
                )
            }
            ForEach(model.dropped) { item in
                NavigationLink(value: owner.route(for: ShowRoute(item.show))) {
                    ShowRow(
                        name: item.showName,
                        posterPath: item.showPosterPath,
                        detail: Text("Dropped \(item.droppedAt, format: .dateTime.month(.abbreviated).day().year())"),
                        provider: model.providers[item.showID]
                    )
                }
                .swipeActions {
                    if owner.isYou {
                        Button("Pick Back Up", systemImage: ProfileViewConstants.Symbol.pickUp) {
                            Task { await model.resume(showID: item.showID, name: item.showName) }
                        }
                        .tint(Palette.prominentFill)
                    }
                }
            }
        }
    }
}

/// The member's lists, each with a cover of its newest posters and how many shows it holds; on your own profile, a way to start one.
struct ListsSection: View {
    let model: ProfileModel
    let owner: ProfileOwner
    let onNewList: () -> Void

    var body: some View {
        Section {
            if owner.isYou {
                Button("New List", systemImage: ProfileViewConstants.Symbol.newList, action: onNewList)
                    .accessibilityIdentifier(AccessibilityID.Profile.newList)
            }
            if model.lists.isEmpty {
                EmptyState(
                    "No Lists Yet",
                    systemImage: ProfileViewConstants.Symbol.listsEmpty,
                    description: owner.isYou
                        ? Text("Group shows any way you like, such as comfort shows or ones to watch together.")
                        : Text("@\(owner.member.username) hasn't made any lists.")
                )
            }
            ForEach(model.lists, id: \.list.id) { summary in
                NavigationLink(value: PeopleRoute.list(ListRoute(id: summary.list.id, owner: owner.member, name: summary.list.name))) {
                    ListRow(summary: summary) {}
                }
            }
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    let owner = PreviewSamples.owner
    NavigationStack {
        List {
            WatchlistSection(model: model, owner: owner)
            DroppedSection(model: model, owner: owner)
            ListsSection(model: model, owner: owner) {}
        }
    }
    .task { await model.load() }
}
