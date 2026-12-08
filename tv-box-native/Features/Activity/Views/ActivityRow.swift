import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// One thing someone did, as one clean line like Messages: their face, what they did in a sentence with when, the stars or
/// episodes under it, and the show's poster at the end; a follow offers Follow there instead. Saving the show is a swipe
/// or a long press away, so the row stays quiet.
struct ActivityRow: View {
    let item: ActivityFeedItem
    let model: ActivityModel
    let library: UserLibrary

    var body: some View {
        HStack(alignment: .center, spacing: Metrics.spacingSmall) {
            NavigationLink(value: destination) {
                HStack(alignment: .top, spacing: Metrics.spacingSmall) {
                    monogram(for: item.actorID, size: ActivityViewConstants.rowMonogramSize)
                    VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                        Text("\(sentence) \(Text("· \(when)").foregroundStyle(Palette.secondaryText))")
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                        details
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if case .show(let event) = item {
                        PosterImage(path: event.showPosterPath, size: .w185, compact: true)
                            .frame(width: ActivityViewConstants.rowPosterWidth)
                            .zoomSource(zoomID)
                    }
                }
                .contentShape(.rect)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken)
            }
            .buttonStyle(.plain)
            .navigationLinkIndicatorVisibility(.hidden)
            .accessibilityIdentifier(AccessibilityID.Activity.row(item.id))
            followButton
        }
        .padding(.vertical, Metrics.spacingXSmall)
        .contextMenu {
            if case .show(let event) = item, !isTracked(event.showID) {
                WatchlistMenuButton(event: event, library: library)
            }
            ActivityPersonMenu(item: item, model: model)
        }
        .swipeActions(edge: .leading) {
            if case .show(let event) = item, !isTracked(event.showID) {
                WatchlistMenuButton(event: event, library: library)
                    .tint(Palette.prominentFill)
            }
        }
    }

    private var zoomID: String {
        ActivityViewConstants.zoomPrefix + item.id
    }

    private var destination: PeopleRoute {
        switch item {
        case .show(let event):
            .show(ShowRoute(id: event.showID, name: event.showName, posterPath: event.showPosterPath, zoomSource: zoomID))
        case .follow(let event):
            .member(MemberRoute(id: event.followedID, username: event.followedUsername))
        }
    }

    /// The stars someone gave, or how many episodes a finish took, with a dot in the app's blue while it's new.
    @ViewBuilder private var details: some View {
        HStack(spacing: Metrics.spacingXSmall) {
            if case .show(let event) = item {
                if let rating = event.rating {
                    StarRow(rating: rating)
                } else if let episodes = event.episodeCount {
                    Text("^[\(episodes) episode](inflect: true)")
                        .textRole(.meta)
                }
            }
            newDot
        }
    }

    @ViewBuilder private var newDot: some View {
        if model.isNew(item) {
            Circle()
                .fill(Palette.accent)
                .frame(width: ActivityViewConstants.newDotSize, height: ActivityViewConstants.newDotSize)
                .accessibilityHidden(true)
        }
    }

    private func monogram(for id: UUID, size: CGFloat) -> some View {
        Group {
            if let member = model.member(id) {
                Monogram(name: PersonName(member), size: size, textStyle: .caption)
            } else {
                Circle().fill(Palette.quietFill)
                    .frame(width: size, height: size)
            }
        }
    }

    /// Following someone the feed just introduced, or following back; nothing when you already do.
    @ViewBuilder private var followButton: some View {
        if case .follow(let event) = item, let suggested {
            Button(model.isMe(event.followedID) ? "Follow Back" : "Follow") {
                Task { await model.follow(suggested) }
            }
            .buttonStyle(.chip)
            .accessibilityLabel(Text("Follow @\(suggested.username)"))
            .accessibilityIdentifier(AccessibilityID.Activity.followSuggested(item.id))
        }
    }

    /// Whom a follow event suggests following: the person who followed you, or whom a friend followed, when you don't yet.
    private var suggested: Member? {
        guard case .follow(let event) = item else { return nil }
        let id = model.isMe(event.followedID) ? event.followerID : event.followedID
        guard !model.isMe(id), !model.isFollowing(id) else { return nil }
        return model.member(id)
    }

    /// True once the member has rated or started the show, when saving it for later would mean nothing.
    private func isTracked(_ showID: Int) -> Bool {
        library.ratings.contains(showID: showID) || library.started.contains(showID: showID)
    }

    /// "Finished", "Rated", or "Rated Season 2".
    private func verb(_ event: GroupActivityEvent) -> LocalizedStringKey {
        if let season = event.seasonNumber { return "Rated Season \(season)" }
        return event.finished ? "Finished" : "Rated"
    }

    /// "Ada finished The Bear", with the names in bold; VoiceOver reads it for every kind of row.
    private var sentence: Text {
        let who = Text(name(of: item.actorID, fallback: actorUsername)).fontWeight(.semibold)
        switch item {
        case .show(let event):
            let show = Text(event.showName).fontWeight(.semibold)
            if let season = event.seasonNumber { return Text("\(who) rated Season \(season) of \(show)") }
            if event.finished { return Text("\(who) finished \(show)") }
            return Text("\(who) rated \(show)")
        case .follow(let event):
            let followed = Text(name(of: event.followedID, fallback: event.followedUsername, asObject: true)).fontWeight(.semibold)
            return Text("\(who) followed \(followed)")
        }
    }

    private var actorUsername: String? {
        switch item {
        case .show(let event): event.username
        case .follow(let event): event.followerUsername
        }
    }

    /// The row in words for VoiceOver: whether it is new, the sentence, the stars, and when.
    private var spoken: Text {
        var words = Text("\(sentence), \(when)")
        if case .show(let event) = item, let episodes = event.episodeCount {
            words = Text("\(words), ^[\(episodes) episode](inflect: true)")
        }
        if case .show(let event) = item, let rating = event.rating {
            words = Text("\(words), \(rating, format: .number) stars")
        }
        return model.isNew(item) ? Text("New, \(words)") : words
    }

    private var when: Text {
        item.isUndated ? Text("A while ago") : Text(item.at, format: .relative(presentation: .named))
    }

    /// "You" for the member, or "you" when they were followed, otherwise the person's name.
    private func name(of id: UUID, fallback: String?, asObject: Bool = false) -> String {
        if model.isMe(id) { return asObject ? String(localized: "you") : String(localized: "You") }
        if let member = model.member(id) { return PersonName(member).full }
        return fallback.map { "@\($0)" } ?? String(localized: "Someone")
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
        .accessibilityLabel(Text("\(rating, format: .number) stars"))
    }

    private func symbol(for place: Double) -> String {
        if rating >= place { return ShowDetailViewConstants.Symbol.starFull }
        if rating >= place - DataLimits.ratingStep { return ShowDetailViewConstants.Symbol.starHalf }
        return ShowDetailViewConstants.Symbol.starEmpty
    }
}

/// Saves a friend's show to the watchlist or takes it off, for a row's long press and its swipe.
private struct WatchlistMenuButton: View {
    let event: GroupActivityEvent
    let library: UserLibrary

    var body: some View {
        let saved = library.watchlist.contains(showID: event.showID)
        Button {
            Task {
                if saved {
                    let message = String(localized: "Removed \(event.showName) from Watchlist")
                    await library.watchlist.remove(showID: event.showID, undoMessage: message)
                } else {
                    let show = ShowRef(id: event.showID, name: event.showName, posterPath: event.showPosterPath)
                    await library.watchlist.save(WatchlistItem.draft(userID: library.userID, show: show, at: .now))
                }
            }
        } label: {
            Label(
                saved ? "Remove from Watchlist" : "Add to Watchlist",
                systemImage: saved ? ActivityViewConstants.Symbol.saved : ActivityViewConstants.Symbol.save
            )
        }
        .accessibilityIdentifier(AccessibilityID.Activity.save(event.showID))
    }
}

/// The long-press actions on someone's activity: the show, their profile, their diary of it, Compare, and following them.
struct ActivityPersonMenu: View {
    let item: ActivityFeedItem
    let model: ActivityModel
    @Environment(\.peopleStack) private var stack

    var body: some View {
        if case .show(let event) = item {
            let show = ShowRoute(id: event.showID, name: event.showName, posterPath: event.showPosterPath)
            Button("Open Show", systemImage: ActivityViewConstants.Symbol.openShow) { stack?.open(.show(show)) }
            if let member = model.member(event.userID) {
                Button("@\(member.username)'s Diary of \(event.showName)", systemImage: ActivityViewConstants.Symbol.diary) {
                    stack?.open(.diary(MemberRoute(member), show))
                }
            }
        }
        if let member = model.member(item.actorID), !model.isMe(member.id) {
            PersonActions(member: member, model: model)
        }
    }
}

/// Opening a person's profile and following or unfollowing them, shared by every long press in Activity.
struct PersonActions: View {
    let member: Member
    let model: ActivityModel
    @Environment(\.peopleStack) private var stack

    var body: some View {
        Button("View @\(member.username)'s Profile", systemImage: ActivityViewConstants.Symbol.profile) {
            stack?.open(.member(MemberRoute(member)))
        }
        Button("Compare with @\(member.username)", systemImage: ActivityViewConstants.Symbol.compare) {
            stack?.open(.compare(MemberRoute(member)))
        }
        if model.isFollowing(member.id) {
            Button("Unfollow @\(member.username)", systemImage: PeopleViewConstants.Symbol.unfollow, role: .destructive) {
                Task { await model.unfollow(member) }
            }
        } else {
            Button("Follow @\(member.username)", systemImage: PeopleViewConstants.Symbol.follow) {
                Task { await model.follow(member) }
            }
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.activity
    NavigationStack {
        List {
            let library = PreviewSamples.environment().data.members.library(for: PreviewSamples.user.id)
            ForEach(model.days.flatMap(\.items)) { item in
                ActivityRow(item: item, model: model, library: library)
            }
        }
    }
    .task { await model.load() }
}

#Preview("Long-press menus") {
    @Previewable @State var model = PreviewSamples.activity
    VStack {
        if let item = model.days.first?.items.first {
            Menu("Row Menu") { ActivityPersonMenu(item: item, model: model) }
        }
        if let member = model.people.first?.member {
            Menu("Person Menu") { PersonActions(member: member, model: model) }
        }
    }
    .task { await model.load() }
}
