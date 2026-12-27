import SwiftUI
import TVBoxActivity
import TVBoxData
import TVBoxDesignSystem

/// A friend's in-progress show: the poster with their monogram on its corner, their name, and how far along they are.
struct FriendWatchingTile: View {
    let entry: FriendWatchingEntry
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
                Text(entry.activity.showName)
                    .font(.footnote.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                Text(progress)
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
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
            .padding(.trailing, ActivityViewConstants.tileMonogramSize)
            .accessibilityHidden(true)
        }
    }

    /// The friend's monogram on the poster's corner; at the largest text sizes their handle beneath says who it is instead.
    @ViewBuilder private var badge: some View {
        if !typeSize.isAccessibilitySize, let member = model.member(entry.userID) {
            Monogram(name: PersonName(member), size: ActivityViewConstants.tileMonogramSize)
                .overlay { Circle().stroke(.background, lineWidth: ActivityViewConstants.badgeRing) }
                .offset(x: ActivityViewConstants.tileBadgeOffset, y: ActivityViewConstants.tileBadgeOffset)
        }
    }

    /// "@ada · 3 of 8", or just their handle before they watch an episode.
    private var progress: String {
        let handle = model.member(entry.userID).map { "@\($0.username)" } ?? entry.username.map { "@\($0)" } ?? ""
        guard entry.activity.watchedCount > 0, let total = entry.activity.totalEpisodes else { return handle }
        let count = String(AttributedString(localized: "\(entry.activity.watchedCount) of ^[\(total) episode](inflect: true)").characters)
        return handle.isEmpty ? count : "\(handle) · \(count)"
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.activity
    NavigationStack {
        HStack(alignment: .top) {
            ForEach(model.watching) { entry in
                FriendWatchingTile(entry: entry, model: model)
                    .frame(width: ActivityViewConstants.tileWidth)
            }
        }
    }
    .task { await model.load() }
}
