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
            if model.isFiltering {
                ActivityFilterChips(model: model)
                    .padding(.top, Metrics.spacingXSmall)
            }
            PosterGrid(spacing: Metrics.spacingMedium) {
                ForEach(model.watching) { entry in
                    FriendWatchingTile(entry: entry, model: model)
                }
            }
            .padding(.vertical, Metrics.spacingMedium)
            .pageMargins()
            .motionSensitiveAnimation(.snappy, value: model.watching.map(\.id))
        }
        .navigationTitle("Watching Now")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ActivityFilterButton(model: model)
            }
        }
        .overlay {
            if model.watching.isEmpty {
                if model.isFiltering {
                    ContentUnavailableView {
                        Label("No Matching Shows", systemImage: ActivityViewConstants.Symbol.filter)
                    } actions: {
                        Button("Clear Filters") { model.clearFilters() }
                            .accessibilityIdentifier(AccessibilityID.Activity.clearFilters)
                    }
                } else {
                    ContentUnavailableView(
                        "Nobody's Watching Right Now",
                        systemImage: ActivityViewConstants.Symbol.empty,
                        description: Text("Shows friends are partway through land here.")
                            .foregroundStyle(Palette.secondaryText)
                    )
                }
            }
        }
    }
}

#Preview {
    let environment = PreviewSamples.environment()
    NavigationStack {
        FriendsWatchingView(model: environment.data.members.activity(for: PreviewSamples.user.id))
    }
}
