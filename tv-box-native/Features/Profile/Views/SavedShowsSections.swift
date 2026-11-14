import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The watchlist; on your own profile, swipe a show away to take it off, with an undo.
struct WatchlistSection: View {
    let model: ProfileModel
    let owner: ProfileOwner

    var body: some View {
        Section {
            if model.watchlist.isEmpty {
                ContentUnavailableView(
                    "Nothing Saved for Later",
                    systemImage: ProfileViewConstants.Symbol.watchlistEmpty,
                    description: owner.isYou
                        ? Text("Add a show to your watchlist from its page.")
                        : Text("@\(owner.member.username) hasn't saved any shows.")
                )
            }
            ForEach(model.watchlist) { item in
                NavigationLink(value: owner.route(for: ShowRoute(item))) {
                    ShowRow(
                        name: item.showName,
                        posterPath: item.showPosterPath,
                        detail: Text("Added \(item.addedAt, format: .dateTime.month(.abbreviated).day().year())")
                    )
                }
                .swipeActions {
                    if owner.isYou {
                        Button("Remove", systemImage: ProfileViewConstants.Symbol.remove, role: .destructive) {
                            Task { await model.removeFromWatchlist(showID: item.showID, name: item.showName) }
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
                ContentUnavailableView(
                    "Nothing Dropped",
                    systemImage: ProfileViewConstants.Symbol.droppedEmpty,
                    description: owner.isYou
                        ? Text("Shows you stop watching land here, ready to pick back up.")
                        : Text("@\(owner.member.username) hasn't dropped any shows.")
                )
            }
            ForEach(model.dropped) { item in
                NavigationLink(value: owner.route(for: ShowRoute(id: item.showID, name: item.showName, posterPath: item.showPosterPath))) {
                    ShowRow(
                        name: item.showName,
                        posterPath: item.showPosterPath,
                        detail: Text("Dropped \(item.droppedAt, format: .dateTime.month(.abbreviated).day().year())")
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
                ContentUnavailableView(
                    "No Lists Yet",
                    systemImage: ProfileViewConstants.Symbol.listsEmpty,
                    description: owner.isYou
                        ? Text("Group shows any way you like, such as comfort shows or ones to watch together.")
                        : Text("@\(owner.member.username) hasn't made any lists.")
                )
            }
            ForEach(model.lists, id: \.list.id) { summary in
                NavigationLink(value: PeopleRoute.list(ListRoute(id: summary.list.id, owner: owner.member, name: summary.list.name))) {
                    ListRow(summary: summary)
                }
            }
        }
    }
}

/// A list as a row: its poster collage, its name, and how many shows it holds.
private struct ListRow: View {
    let summary: ShowListSummary

    var body: some View {
        HStack(spacing: Metrics.spacingSmall) {
            PosterCollage(paths: summary.coverPosterPaths)
                .frame(width: ProfileViewConstants.collageWidth)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(summary.list.name)
                    .font(.body.weight(.semibold))
                Text("^[\(summary.itemCount) show](inflect: true)")
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    @Previewable @State var model = AppEnvironment(mode: .uiTest(.watching)).data.members.profile(for: AppUser.sample().id)
    let owner = ProfileOwner(member: MemberRoute(id: AppUser.sample().id, username: AppUser.sample().username), isYou: true)
    NavigationStack {
        List {
            WatchlistSection(model: model, owner: owner)
            DroppedSection(model: model, owner: owner)
            ListsSection(model: model, owner: owner) {}
        }
    }
    .task { await model.load() }
}
