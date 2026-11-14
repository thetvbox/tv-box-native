import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// A friend's in-progress show: the poster with their monogram on its corner, their name, and how far along they are.
struct FriendWatchingTile: View {
    let entry: FriendWatchingEntry
    let model: ActivityModel
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationLink(value: PeopleRoute.show(route)) {
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                PosterImage(path: entry.activity.showPosterPath)
                    .overlay(alignment: .bottomTrailing) { badge }
                    .zoomSource(zoomID)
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
        .buttonStyle(.plain)
        .accessibilityIdentifier(AccessibilityID.Activity.tile(entry.id))
        .contextMenu {
            if let member = model.member(entry.userID) {
                PersonActions(member: member, model: model)
            }
        }
    }

    private var zoomID: String {
        ActivityViewConstants.zoomPrefix + entry.id
    }

    private var route: ShowRoute {
        ShowRoute(id: entry.activity.showID, name: entry.activity.showName, posterPath: entry.activity.showPosterPath, zoomSource: zoomID)
    }

    /// The friend's monogram on the poster's corner; at the largest text sizes their handle beneath says who it is instead.
    @ViewBuilder private var badge: some View {
        if !typeSize.isAccessibilitySize, let member = model.member(entry.userID) {
            Monogram(name: PersonName(member), size: ActivityViewConstants.tileMonogramSize, textStyle: .caption)
                .overlay { Circle().stroke(.background, lineWidth: ActivityViewConstants.badgeRing) }
                .offset(x: ActivityViewConstants.tileBadgeOffset, y: ActivityViewConstants.tileBadgeOffset)
        }
    }

    /// "@ada · 3 of 8", or just their handle before they watch an episode.
    private var progress: String {
        let handle = model.member(entry.userID).map { "@\($0.username)" } ?? entry.username.map { "@\($0)" } ?? ""
        guard entry.activity.watchedCount > 0, let total = entry.activity.totalEpisodes else { return handle }
        return String(localized: "\(handle) · \(entry.activity.watchedCount) of \(total) episodes")
    }
}

#Preview {
    @Previewable @State var model = AppEnvironment(mode: .uiTest(.watching)).data.members.activity(for: AppUser.sample().id)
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
