import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// Everything friends are watching now, friend by friend: their face and name, which open their profile, over their shows.
struct FriendsWatchingView: View {
    let model: ActivityModel

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Metrics.spacingLarge) {
                ForEach(model.watching) { friend in
                    VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                        FriendLink(userID: friend.userID, username: friend.latest.username, model: model) {
                            Text("^[\(friend.entries.count) show](inflect: true)")
                                .textRole(.meta)
                        }
                        .pageMargins()
                        WatchingShelf(cards: friend.entries) { entry in
                            FriendWatchingTile(entry: entry, caption: .show, model: model)
                        }
                    }
                }
            }
            .padding(.vertical, Metrics.spacingMedium)
            .motionSensitiveAnimation(.snappy, value: model.watching)
        }
        .navigationTitle("Watching Now")
        .overlay {
            if model.watching.isEmpty {
                EmptyState(
                    "Nobody's Watching Right Now",
                    systemImage: ActivityViewConstants.Symbol.empty,
                    description: Text("Shows friends are partway through land here.")
                )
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
