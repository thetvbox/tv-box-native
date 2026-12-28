import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// One thing a friend did, on their card for the day: the show's poster, what they did, the show, and its stars.
struct ActivityRow: View {
    let item: ActivityFeedItem
    let model: ActivityModel
    let library: UserLibrary
    let reactions: ReactionsModel
    // periphery:ignore - read through its binding
    @State private var leaving: Member?

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            entry
            ReactionChips(item: item, reactions: reactions)
        }
        .contentShape(.contextMenuPreview, .rect(cornerRadius: Metrics.cardCornerRadius).inset(by: -Metrics.spacingXSmall))
        .contextMenu {
            ReactionMenu(item: item, reactions: reactions)
            if case .show(let event) = item, !isTracked(event.showID) {
                WatchlistMenuButton(event: event, library: library)
            }
            ActivityPersonMenu(item: item, model: model, leaving: $leaving)
        }
        .confirmsUnfollow($leaving) { await model.unfollow($0) }
    }

    /// At the largest text sizes the save button drops below the row, as the stars alone then fill a card's width.
    private var entry: some View {
        AdaptiveStack(regular: HStackLayout(alignment: .top, spacing: Metrics.spacingSmall)) {
            NavigationLink(value: destination) {
                Group {
                    switch item {
                    case .show(let event): showContent(event)
                    case .follow(let event): followContent(event)
                    }
                }
                .contentShape(.rect)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(AccessibilityID.Activity.row(item.id))
            trailingAction
        }
    }

    private var zoomID: String {
        ActivityViewConstants.zoomPrefix + item.id
    }

    private var destination: PeopleRoute {
        switch item {
        case .show(let event):
            .show(ShowRoute(event.show, zoomSource: zoomID))
        case .follow(let event):
            .member(MemberRoute(id: event.followedID, username: event.followedUsername))
        }
    }

    /// The poster, then what they did, the show's name, and the stars or episodes it took.
    private func showContent(_ event: GroupActivityEvent) -> some View {
        AdaptiveStack(regular: HStackLayout(alignment: .top, spacing: Metrics.spacingSmall)) {
            PosterImage(path: event.showPosterPath, size: .w185, compact: true)
                .frame(width: ActivityViewConstants.cardPosterWidth)
                .zoomSource(zoomID)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                verbLabel(event)
                Text(event.showName)
                    .textRole(.cardTitle)
                    .fixedSize(horizontal: false, vertical: true)
                if let rating = event.rating {
                    StarRow(rating: rating)
                }
                if let episodes = event.episodeCount {
                    Text("^[\(episodes) episode](inflect: true)")
                        .textRole(.meta)
                        .foregroundStyle(Palette.secondaryText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func verbLabel(_ event: GroupActivityEvent) -> some View {
        Text(verb(event))
            .textRole(.eyebrow)
            .foregroundStyle(event.finished ? Palette.success : Palette.secondaryText)
    }

    /// The face of whom they followed, standing where a show's poster would.
    private func followContent(_ event: FollowActivityEvent) -> some View {
        AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall)) {
            ActorMonogram(id: event.followedID, model: model, size: ActivityViewConstants.rowMonogramSize)
                .frame(width: ActivityViewConstants.cardPosterWidth)
            Text("Followed \(followed(event))")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func followed(_ event: FollowActivityEvent) -> Text {
        Text(model.displayName(of: event.followedID, fallback: event.followedUsername, asObject: true)).fontWeight(.semibold)
    }

    /// Saving a friend's show for later, or following someone the feed just introduced; nothing when there's nothing to do.
    @ViewBuilder private var trailingAction: some View {
        switch item {
        case .show(let event) where !isTracked(event.showID):
            WatchlistChip(event: event, library: library)
        case .follow(let event):
            if let suggested {
                Button(model.isMe(event.followedID) ? "Follow Back" : "Follow") {
                    Task { await model.follow(suggested) }
                }
                .buttonStyle(.chip)
                .accessibilityLabel(Text("Follow @\(suggested.username)"))
                .accessibilityIdentifier(AccessibilityID.Activity.followSuggested(item.id))
            }
        default:
            EmptyView()
        }
    }

    /// Whom a follow event suggests following: the person who followed you, or whom a friend followed, when you don't yet.
    private var suggested: Member? {
        guard case .follow(let event) = item else { return nil }
        let id = model.isMe(event.followedID) ? event.followerID : event.followedID
        guard !model.isMe(id), model.state(of: id) == .none else { return nil }
        return model.member(id)
    }

    /// True once the member has rated, started, or watched some of the show, when saving it for later would mean nothing.
    private func isTracked(_ showID: Int) -> Bool {
        library.ratings.contains(showID: showID) || library.started.contains(showID: showID) || library.watched.hasStarted(showID: showID)
    }

    /// "Finished", "Rated", or "Rated Season 2".
    private func verb(_ event: GroupActivityEvent) -> LocalizedStringKey {
        if let season = event.seasonNumber { return "Rated Season \(season)" }
        return event.finished ? "Finished" : "Rated"
    }

    /// "Ada finished The Bear", with the names in bold; VoiceOver reads it for every kind of row.
    private var sentence: Text {
        let who = Text(model.displayName(of: item.actorID, fallback: item.actorUsername)).fontWeight(.semibold)
        switch item {
        case .show(let event):
            let show = Text(event.showName).fontWeight(.semibold)
            if let season = event.seasonNumber { return Text("\(who) rated Season \(season) of \(show)") }
            if event.finished { return Text("\(who) finished \(show)") }
            return Text("\(who) rated \(show)")
        case .follow(let event):
            return Text("\(who) followed \(followed(event))")
        }
    }

    /// The row in words for VoiceOver: whether it is new, the sentence, the stars, and when.
    private var spoken: Text {
        var words = Text("\(sentence), \(item.relativeWhen)")
        if case .show(let event) = item, let episodes = event.episodeCount {
            words = Text("\(words), ^[\(episodes) episode](inflect: true)")
        }
        if case .show(let event) = item, let rating = event.rating {
            words = Text("\(words), \(Text.stars(rating))")
        }
        return model.isNew(item) ? Text("New, \(words)") : words
    }
}

/// The stars someone gave, five across with halves, like a rating in the App Store.
struct StarRow: View {
    let rating: Double

    var body: some View {
        HStack(spacing: ActivityViewConstants.starSpacing) {
            ForEach(1...Int(DataLimits.maximumRating), id: \.self) { place in
                Image(systemName: symbol(for: Double(place)))
            }
        }
        .font(.footnote)
        .foregroundStyle(Palette.accent)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(.stars(rating))
    }

    private func symbol(for place: Double) -> String {
        if rating >= place { return ShowDetailViewConstants.Symbol.starFull }
        if rating >= place - DataLimits.ratingStep { return ShowDetailViewConstants.Symbol.starHalf }
        return ShowDetailViewConstants.Symbol.starEmpty
    }
}

/// A bookmark chip, the same size as Follow, that saves a friend's show to the watchlist or takes it off.
private struct WatchlistChip: View {
    let event: GroupActivityEvent
    let library: UserLibrary

    var body: some View {
        let saved = library.watchlist.contains(showID: event.showID)
        Button {
            Task { await library.toggleWatchlist(event.show) }
        } label: {
            Label(saved ? "Saved" : "Save", systemImage: saved ? ActivityViewConstants.Symbol.saved : ActivityViewConstants.Symbol.save)
                .labelStyle(.iconOnly)
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(ChipButtonStyle(isSelected: saved))
        .sensoryFeedback(.success, trigger: saved) { _, now in now }
        .accessibilityLabel(saved ? Text("Remove \(event.showName) from Watchlist") : Text("Add \(event.showName) to Watchlist"))
        .accessibilityIdentifier(AccessibilityID.Activity.save(event.showID))
    }
}

/// The same choice in a row's long press.
private struct WatchlistMenuButton: View {
    let event: GroupActivityEvent
    let library: UserLibrary

    var body: some View {
        let saved = library.watchlist.contains(showID: event.showID)
        Button {
            Task { await library.toggleWatchlist(event.show) }
        } label: {
            Label(
                saved ? "Remove from Watchlist" : "Add to Watchlist",
                systemImage: saved ? ActivityViewConstants.Symbol.saved : ActivityViewConstants.Symbol.save
            )
        }
    }
}

/// The long-press actions on someone's activity: the show, their profile, their diary of it, Compare, and following them.
struct ActivityPersonMenu: View {
    let item: ActivityFeedItem
    let model: ActivityModel
    /// Someone private about to be unfollowed, whom the row checks about first.
    @Binding var leaving: Member?
    @Environment(\.peopleStack) private var stack

    var body: some View {
        if case .show(let event) = item {
            let show = ShowRoute(event.show)
            Button("Open Show", systemImage: ActivityViewConstants.Symbol.openShow) { stack?.open(.show(show)) }
            if let member = model.member(event.userID) {
                Button("@\(member.username)'s Diary of \(event.showName)", systemImage: ActivityViewConstants.Symbol.diary) {
                    stack?.open(.diary(MemberRoute(member), show))
                }
            }
        }
        if let member = model.member(item.actorID), !model.isMe(member.id) {
            PersonActions(member: member, model: model, leaving: $leaving)
        }
    }
}

/// Opening a person's profile and following or unfollowing them, shared by every long press in Activity.
struct PersonActions: View {
    let member: Member
    let model: ActivityModel
    /// Someone private about to be unfollowed, whom the row checks about first.
    @Binding var leaving: Member?
    @Environment(\.peopleStack) private var stack

    var body: some View {
        Button("View @\(member.username)'s Profile", systemImage: ActivityViewConstants.Symbol.profile) {
            stack?.open(.member(MemberRoute(member)))
        }
        Button("Compare with @\(member.username)", systemImage: ActivityViewConstants.Symbol.compare) {
            stack?.open(.compare(MemberRoute(member)))
        }
        switch model.state(of: member.id) {
        case .following:
            Button("Unfollow @\(member.username)", systemImage: PeopleViewConstants.Symbol.unfollow, role: .destructive) {
                $leaving.leave(member) { await model.unfollow($0) }
            }
        case .requested:
            EmptyView()
        case .none:
            Button("Follow @\(member.username)", systemImage: PeopleViewConstants.Symbol.follow) {
                Task { await model.follow(member) }
            }
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.activity
    NavigationStack {
        ScrollView {
            let library = PreviewSamples.environment().data.members.library(for: PreviewSamples.user.id)
            ForEach(model.days.flatMap(\.items)) { item in
                ActivityRow(item: item, model: model, library: library, reactions: PreviewSamples.reactions)
            }
        }
    }
    .task { await model.load() }
}

#Preview("Long-press menus") {
    @Previewable @State var model = PreviewSamples.activity
    VStack {
        if let item = model.days.first?.items.first {
            Menu("Row Menu") { ActivityPersonMenu(item: item, model: model, leaving: .constant(nil)) }
        }
        if let member = model.watching.first.flatMap({ model.member($0.userID) }) {
            Menu("Person Menu") { PersonActions(member: member, model: model, leaving: .constant(nil)) }
        }
    }
    .task { await model.load() }
}
