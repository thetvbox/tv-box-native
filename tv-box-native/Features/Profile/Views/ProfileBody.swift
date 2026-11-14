import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// A profile below its header: stats, the rating chart, and the Diary, History, Watchlist, Dropped, and Lists sections.
struct ProfileBody<Header: View>: View {
    let model: ProfileModel
    let owner: ProfileOwner
    @ViewBuilder let header: Header
    @State private var section: ProfileSection = .diary
    @State private var order: HistoryOrder = .recent
    @State private var filter = HistoryFilter()
    @State private var filtering = false
    @State private var naming = false
    @State private var listName = ""

    var body: some View {
        List {
            Section {
                header
                if let message = model.loadError {
                    ErrorText(message: message, alignment: .center)
                }
            }
            .listRowBackground(Color.clear)
            Section {
                ProfileStatsView(stats: model.stats) { show($0) }
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
            if !model.ratings.isEmpty {
                Section {
                    RatingChart(distribution: model.ratings, owner: owner)
                }
            }
            Section {
                sectionPicker
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
            sectionContent
        }
        .refreshable { await model.refresh() }
        .motionSensitiveAnimation(.snappy, value: section)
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

    @ViewBuilder private var sectionContent: some View {
        switch section {
        case .diary:
            DiarySection(model: model, owner: owner)
        case .history:
            HistorySection(model: model, owner: owner, order: $order, filter: $filter) { filtering = true }
        case .watchlist:
            WatchlistSection(model: model, owner: owner)
        case .dropped:
            DroppedSection(model: model, owner: owner)
        case .lists:
            ListsSection(model: model, owner: owner) { naming = true }
        }
    }

    /// Segments like the App Store's, turning into a menu once the largest text sizes would squeeze five labels.
    private var sectionPicker: some View {
        Picker("Section", selection: $section) {
            Text("Diary").tag(ProfileSection.diary)
            Text("History").tag(ProfileSection.history)
            Text("Watchlist").tag(ProfileSection.watchlist)
            Text("Dropped").tag(ProfileSection.dropped)
            Text("Lists").tag(ProfileSection.lists)
        }
        .adaptivePickerStyle()
        .accessibilityIdentifier(AccessibilityID.Profile.sections)
    }

    /// Opens a section from its stat; Finished clears the filters and orders by finish date, so the list starts with what was counted.
    private func show(_ target: ProfileSection) {
        if target == .history {
            filter = HistoryFilter()
            order = .finished
        }
        section = target
    }

    private func createList() {
        let name = listName
        listName = ""
        Task {
            if await model.createList(named: name) { section = .lists }
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    let owner = PreviewSamples.owner
    NavigationStack {
        ProfileBody(model: model, owner: owner) {
            Text(verbatim: "@\(owner.member.username)")
        }
    }
    .task { await model.load() }
}
