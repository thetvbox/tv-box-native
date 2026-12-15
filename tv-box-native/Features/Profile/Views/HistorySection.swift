import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// Finished shows in the order picked, or grouped by service, narrowed by the filters.
struct HistorySection: View {
    let model: ProfileModel
    let owner: ProfileOwner
    let order: HistoryOrder
    @Binding var filter: HistoryFilter

    var body: some View {
        if model.history.isEmpty {
            Section {
                ContentUnavailableView(
                    "Nothing Finished Yet",
                    systemImage: ProfileViewConstants.Symbol.historyEmpty,
                    description: owner.isYou
                        ? Text("Shows land here once every episode is watched, or once you rate them.")
                        : Text("@\(owner.member.username) hasn't finished or rated a show yet.")
                )
            }
        } else if order == .service {
            let groups = model.historyByService(filteredBy: filter)
            if groups.isEmpty {
                Section { noMatches }
            }
            ForEach(groups) { group in
                Section {
                    ForEach(group.shows, id: \.showID) { show in row(show) }
                } header: {
                    SectionTitle(group.provider.map { Text($0.name) } ?? Text("Not Streaming"))
                }
            }
        } else {
            let shows = model.history(filteredBy: filter, order: order)
            Section {
                if shows.isEmpty {
                    noMatches
                } else {
                    ForEach(shows, id: \.showID) { show in row(show) }
                }
            }
        }
    }

    private var noMatches: some View {
        ContentUnavailableView {
            Label("No Matching Shows", systemImage: ProfileViewConstants.Symbol.filter)
        } description: {
            Text("No finished shows match those filters.")
                .foregroundStyle(Palette.secondaryText)
        } actions: {
            Button("Clear Filters") { filter = HistoryFilter() }
                .secondaryActionStyle()
                .accessibilityIdentifier(AccessibilityID.Profile.clearFilters)
        }
    }

    private func row(_ show: ShowActivity) -> some View {
        NavigationLink(value: owner.route(for: ShowRoute(id: show.showID, name: show.showName, posterPath: show.showPosterPath))) {
            ShowRow(
                name: show.showName, posterPath: show.showPosterPath, detail: detail(show), rating: show.rating,
                provider: model.providers[show.showID]
            )
        }
    }

    private func detail(_ show: ShowActivity) -> Text {
        if show.finishedAtUnknown { return Text("Finished a while ago") }
        if let finished = show.finishedAt { return Text("Finished \(finished, format: .dateTime.month(.abbreviated).day().year())") }
        return Text("Rated")
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    @Previewable @State var filter = HistoryFilter()
    let owner = PreviewSamples.owner
    NavigationStack {
        List { HistorySection(model: model, owner: owner, order: .recent, filter: $filter) }
    }
    .task { await model.load() }
}
