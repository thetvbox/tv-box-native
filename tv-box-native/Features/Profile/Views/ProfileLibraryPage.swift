import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// One part of a profile's library on its own page, pushed like a playlist in Music: diary, history, watchlist, dropped, or lists.
struct ProfileLibraryPage: View {
    let model: ProfileModel
    let owner: ProfileOwner
    let section: ProfileSection
    @State private var order: HistoryOrder
    @State private var filter = HistoryFilter()
    @State private var filtering = false
    @State private var naming = false
    @State private var listName = ""

    init(model: ProfileModel, owner: ProfileOwner, section: ProfileSection, order: HistoryOrder = .recent) {
        self.model = model
        self.owner = owner
        self.section = section
        _order = State(initialValue: order)
    }

    var body: some View {
        List {
            switch section {
            case .diary:
                DiarySection(model: model, owner: owner)
            case .history:
                HistorySection(model: model, owner: owner, order: order, filter: $filter)
            case .watchlist:
                WatchlistSection(model: model, owner: owner)
            case .dropped:
                DroppedSection(model: model, owner: owner)
            case .lists:
                ListsSection(model: model, owner: owner) { naming = true }
            }
        }
        .navigationTitle(Text(section.title))
        .navigationBarTitleDisplayMode(.large)
        .accessibilityIdentifier(AccessibilityID.Profile.libraryPage(section.name))
        .toolbar { toolbar }
        .refreshable { await model.refresh() }
        .motionSensitiveAnimation(.snappy, value: order)
        .sensoryFeedback(.selection, trigger: order)
        .sheet(isPresented: $filtering) {
            HistoryFilterSheet(model: model, filter: $filter)
        }
        .alert("New List", isPresented: $naming) {
            TextField("Name", text: $listName)
            Button("Cancel", role: .cancel) { listName = "" }
            Button("Create") { createList() }
                .disabled(listName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        } message: {
            Text("Give the list a name, such as Comfort Shows.")
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        if section == .history, !model.history.isEmpty {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Order", selection: $order) {
                        Text("Recent").tag(HistoryOrder.recent)
                        Text("Top Rated").tag(HistoryOrder.rating)
                        Text("Date Finished").tag(HistoryOrder.finished)
                        Text("Name").tag(HistoryOrder.name)
                        Text("Service").tag(HistoryOrder.service)
                    }
                } label: {
                    Label("Order", systemImage: ProfileViewConstants.Symbol.order)
                }
                .accessibilityIdentifier(AccessibilityID.Profile.historyOrder)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    filtering = true
                } label: {
                    Label(
                        filter.isActive ? "Filters (\(filter.activeCount))" : "Filter",
                        systemImage: filter.isActive ? ProfileViewConstants.Symbol.filterOn : ProfileViewConstants.Symbol.filter
                    )
                }
                .accessibilityIdentifier(AccessibilityID.Profile.historyFilter)
            }
        }
    }

    private func createList() {
        let name = listName
        listName = ""
        Task { _ = await model.createList(named: name) }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    NavigationStack {
        ProfileLibraryPage(model: model, owner: PreviewSamples.owner, section: .history)
    }
    .task { await model.load() }
}
