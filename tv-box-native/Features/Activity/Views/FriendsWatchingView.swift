import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// Everything friends are watching now, as a grid, narrowed by the same filters as the feed.
struct FriendsWatchingView: View {
    let model: ActivityModel

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: ShowsViewConstants.gridMinimumWidth), spacing: Metrics.spacingMedium)]) {
                ForEach(model.watching) { entry in
                    FriendWatchingTile(entry: entry, model: model)
                }
            }
            .padding(Metrics.spacingMedium)
            .motionSensitiveAnimation(.snappy, value: model.watching.map(\.id))
        }
        .navigationTitle("Watching Now")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ActivityFilterMenu(model: model)
            }
        }
        .overlay {
            if model.watching.isEmpty {
                ContentUnavailableView {
                    Label("No Matching Shows", systemImage: ActivityViewConstants.Symbol.filter)
                } actions: {
                    Button("Clear Filters") { model.clearFilters() }
                }
            }
        }
    }
}

#Preview {
    let environment = AppEnvironment(mode: .uiTest(.watching))
    NavigationStack {
        FriendsWatchingView(model: environment.data.members.activity(for: AppUser.sample().id))
    }
}
