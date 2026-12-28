import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// What a friend is partway through: the poster with how far along they are, over who they are or what the show is.
struct FriendWatchingTile: View {
    /// What the words under the poster say.
    enum Caption: Equatable {
        /// Who's watching, the show, and how many more they're partway through.
        case friend(others: Int)
        /// The show and how far along they are, on a page that already says who.
        case show
    }

    let entry: FriendWatchingEntry
    let caption: Caption
    let model: ActivityModel
    // periphery:ignore - read through its binding
    @State private var leaving: Member?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationLink(value: PeopleRoute.show(route)) {
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                PosterImage(path: entry.activity.showPosterPath)
                    .overlay(alignment: .bottom) { progressBar }
                    .zoomSource(zoomID)
                    // After the zoom's source, which iOS 18 cuts to the poster's edges.
                    .overlay(alignment: .bottomTrailing) { badge }
                    .padding(.bottom, Metrics.spacingTiny)
                words
            }
            .accessibilityElement(children: .combine)
            .accessibilityValue(progress ?? Text(verbatim: ""))
        }
        .buttonStyle(.pressable)
        .accessibilityIdentifier(AccessibilityID.Activity.tile(entry.id))
        .contextMenu {
            if let member = model.member(entry.userID) {
                PersonActions(member: member, model: model, leaving: $leaving)
            }
        }
        .confirmsUnfollow($leaving) { await model.unfollow($0) }
    }

    @ViewBuilder private var words: some View {
        switch caption {
        case .friend(let others):
            title(Text(model.member(entry.userID).map { PersonName($0).short } ?? entry.username ?? ""))
            detail(Text(entry.activity.showName))
            if others > 0 { detail(Text("and \(others) more")) }
        case .show:
            title(Text(entry.activity.showName))
            if let progress { detail(progress).accessibilityHidden(true) }
        }
    }

    private func title(_ text: Text) -> some View {
        text.font(.footnote.weight(.semibold))
            .fixedSize(horizontal: false, vertical: true)
    }

    private func detail(_ text: Text) -> some View {
        text.font(.caption)
            .foregroundStyle(Palette.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var zoomID: String {
        ActivityViewConstants.zoomPrefix + entry.id
    }

    private var route: ShowRoute {
        ShowRoute(entry.activity.show, zoomSource: zoomID)
    }

    /// How far through the show the friend is, as a thin bar along the poster's foot like a part-played video.
    @ViewBuilder private var progressBar: some View {
        if let total = entry.activity.totalEpisodes, total > 0, entry.activity.watchedCount > 0 {
            let fraction = min(Double(entry.activity.watchedCount) / Double(total), 1)
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(.black.opacity(ActivityViewConstants.progressTrackOpacity))
                    Capsule().fill(.white)
                        .frame(width: proxy.size.width * fraction)
                }
            }
            .frame(height: ActivityViewConstants.tileProgressHeight)
            .padding(.horizontal, Metrics.spacingXSmall)
            .padding(.bottom, Metrics.spacingXSmall)
            .padding(.trailing, caption == .show ? 0 : ActivityViewConstants.tileMonogramSize)
            .accessibilityHidden(true)
        }
    }

    /// The friend's face on the poster's corner; at the largest text sizes their name beneath says who it is instead.
    @ViewBuilder private var badge: some View {
        if caption != .show, !typeSize.isAccessibilitySize, let member = model.member(entry.userID) {
            Monogram(name: PersonName(member), size: ActivityViewConstants.tileMonogramSize)
                .overlay { Circle().stroke(.background, lineWidth: ActivityViewConstants.badgeRing) }
                .offset(x: ActivityViewConstants.tileBadgeOffset, y: ActivityViewConstants.tileBadgeOffset)
        }
    }

    /// "3 of 8 episodes", or nothing before they watch one.
    private var progress: Text? {
        guard entry.activity.watchedCount > 0, let total = entry.activity.totalEpisodes else { return nil }
        return Text("\(entry.activity.watchedCount) of ^[\(total) episode](inflect: true)")
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.activity
    NavigationStack {
        HStack(alignment: .top) {
            ForEach(model.watching) { friend in
                FriendWatchingTile(entry: friend.latest, caption: .friend(others: friend.others.count), model: model)
                    .frame(width: ActivityViewConstants.tileWidth)
            }
        }
    }
    .task { await model.load() }
}
