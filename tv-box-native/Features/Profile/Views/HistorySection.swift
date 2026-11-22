import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// Finished shows in the order picked, or grouped by service, narrowed by the filters.
struct HistorySection: View {
    let model: ProfileModel
    let owner: ProfileOwner
    @Binding var order: HistoryOrder
    @Binding var filter: HistoryFilter
    let onFilter: () -> Void

    var body: some View {
        // A header, not a row: a menu picker in a row takes the whole row's taps, so the Filter button beside it could not be reached.
        Section {} header: {
            controls
                .textCase(nil)
        }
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

    /// The order menu and the Filter button side by side, stacked once larger text would squeeze them.
    private var controls: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                orderPicker
                Spacer()
                filterButton
            }
            VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                orderPicker
                filterButton
            }
        }
    }

    private var orderPicker: some View {
        Picker(selection: $order) {
            Text("Recent").tag(HistoryOrder.recent)
            Text("Top Rated").tag(HistoryOrder.rating)
            Text("Date Finished").tag(HistoryOrder.finished)
            Text("Name").tag(HistoryOrder.name)
            Text("Service").tag(HistoryOrder.service)
        } label: {
            Label("Order", systemImage: ProfileViewConstants.Symbol.order)
        }
        .pickerStyle(.menu)
        .accessibilityIdentifier(AccessibilityID.Profile.historyOrder)
    }

    private var filterButton: some View {
        Button(action: onFilter) {
            Label(
                filter.isActive ? "Filters (\(filter.activeCount))" : "Filter",
                systemImage: filter.isActive ? ProfileViewConstants.Symbol.filterOn : ProfileViewConstants.Symbol.filter
            )
        }
        .buttonStyle(.borderless)
        .foregroundStyle(Palette.accent)
        .accessibilityIdentifier(AccessibilityID.Profile.historyFilter)
    }

    private var noMatches: some View {
        ContentUnavailableView {
            Label("No Matching Shows", systemImage: ProfileViewConstants.Symbol.filter)
        } description: {
            Text("No finished shows match those filters.")
        } actions: {
            Button("Clear Filters") { filter = HistoryFilter() }
                .buttonStyle(.glass)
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
    @Previewable @State var order = HistoryOrder.recent
    @Previewable @State var filter = HistoryFilter()
    let owner = PreviewSamples.owner
    NavigationStack {
        List { HistorySection(model: model, owner: owner, order: $order, filter: $filter) {} }
    }
    .task { await model.load() }
}
