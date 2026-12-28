import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// Everything one friend did in a day on one card: who and when, then each show or follow, the first few until asked for the rest.
struct FriendDayCard: View {
    let friend: FriendDay
    let model: ActivityModel
    let library: UserLibrary
    let reactions: ReactionsModel
    @State private var showsAll = false

    var body: some View {
        let shown = showsAll ? friend.items[...] : friend.highlights
        let hidden = friend.items.count - shown.count
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            FriendLink(userID: friend.actorID, username: friend.items.first?.actorUsername, model: model, hasNews: hasNews) {
                friend.items.first?.relativeWhen
                    .textRole(.meta)
            }
            ForEach(shown) { item in
                if item.id != shown.first?.id { divider }
                ActivityRow(item: item, model: model, library: library, reactions: reactions)
            }
            if hidden > 0 {
                divider
                ShowAllButton("Show \(hidden) More") { showsAll = true }
                    .frame(minHeight: Metrics.minimumTapTarget)
                    .accessibilityIdentifier(AccessibilityID.Activity.showMore)
            }
        }
        // At its own height first, since posters would give way before words in a card stretched to match the one beside it.
        .fixedSize(horizontal: false, vertical: true)
        .padding(Metrics.spacingMedium)
        .frame(maxHeight: .infinity, alignment: .top)
        .cardBackground()
    }

    private var divider: some View {
        Divider().padding(.leading, ActivityViewConstants.cardPosterWidth + Metrics.spacingSmall)
    }

    private var hasNews: Bool {
        friend.items.contains(where: model.isNew)
    }
}

/// What kind of activity shows, named in the open over the feed it changes; the system's own menu picks another.
struct ActivityKindPicker: View {
    let model: ActivityModel

    var body: some View {
        Picker("Show", selection: Binding(get: { model.kind }, set: { model.choose(kind: $0) })) {
            ForEach(model.kinds) { $0.title }
        }
        .pickerStyle(.menu)
        .fixedSize()
        // The system pads a menu's label, which would stop it short of the cards' edge.
        .padding(.horizontal, -Metrics.spacingXSmall)
        .sensoryFeedback(.selection, trigger: model.kind)
        .accessibilityIdentifier(AccessibilityID.Activity.kind)
    }
}

private extension ActivityKind {
    var title: Text {
        switch self {
        case .everything: Text("All Activity")
        case .finished: Text("Finished")
        case .rated: Text("Ratings")
        case .followed: Text("Follows")
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.activity
    let library = PreviewSamples.environment().data.members.library(for: PreviewSamples.user.id)
    ScrollView {
        ActivityKindPicker(model: model)
        ForEach(model.days.flatMap(\.friends)) { friend in
            FriendDayCard(friend: friend, model: model, library: library, reactions: PreviewSamples.reactions)
        }
    }
    .task { await model.load() }
}
