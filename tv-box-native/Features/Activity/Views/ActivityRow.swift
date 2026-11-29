import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// One thing someone did, like a post in a feed: who and when, the show's poster, name, and stars, and a quick save or follow.
struct ActivityRow: View {
    let item: ActivityFeedItem
    let model: ActivityModel
    let library: UserLibrary

    var body: some View {
        HStack(alignment: .top, spacing: Metrics.spacingSmall) {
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
            .navigationLinkIndicatorVisibility(.hidden)
            .accessibilityIdentifier(AccessibilityID.Activity.row(item.id))
            trailingAction
        }
        .padding(.vertical, Metrics.spacingTiny)
        .contextMenu { ActivityPersonMenu(item: item, model: model) }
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

    /// The poster, then who did it and when, what they did, the show's name, and the stars or episodes it took.
    private func showContent(_ event: GroupActivityEvent) -> some View {
        HStack(alignment: .top, spacing: Metrics.spacingSmall) {
            PosterImage(path: event.showPosterPath, size: .w185, compact: true)
                .frame(width: ActivityViewConstants.cardPosterWidth)
                .zoomSource(zoomID)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                byline
                HStack(alignment: .firstTextBaseline, spacing: Metrics.spacingTiny) {
                    Text(verb(event))
                        .textRole(.eyebrow)
                        .foregroundStyle(event.finished ? Palette.success : Palette.secondaryText)
                    Text("· \(when)")
                        .lineLimit(1)
                }
                .font(.caption)
                .foregroundStyle(Palette.secondaryText)
                .padding(.top, Metrics.spacingTiny)
                Text(event.showName)
                    .textRole(.cardTitle)
                    .lineLimit(ActivityViewConstants.showNameLines)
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

    /// Both people's monograms overlapping, then the sentence and when.
    private func followContent(_ event: FollowActivityEvent) -> some View {
        HStack(spacing: Metrics.spacingSmall) {
            ZStack(alignment: .bottomTrailing) {
                monogram(for: event.followerID, size: ActivityViewConstants.rowMonogramSize)
                monogram(for: event.followedID, size: ActivityViewConstants.followedMonogramSize)
                    .overlay { Circle().stroke(.background, lineWidth: ActivityViewConstants.badgeRing) }
                    .offset(x: ActivityViewConstants.followedOffset, y: ActivityViewConstants.followedOffset)
            }
            .padding(.trailing, ActivityViewConstants.followedOffset)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                sentence
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: Metrics.spacingXSmall) {
                    when
                    newDot
                }
                .textRole(.meta)
                .foregroundStyle(Palette.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// The person's monogram and name, and a dot while it's new.
    private var byline: some View {
        HStack(spacing: Metrics.spacingXSmall) {
            monogram(for: item.actorID, size: ActivityViewConstants.bylineMonogramSize)
            Text(name(of: item.actorID, fallback: actorUsername))
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
            newDot
        }
    }

    @ViewBuilder private var newDot: some View {
        if model.isNew(item) {
            Circle()
                .fill(Palette.accent)
                .frame(width: ActivityViewConstants.newDotSize, height: ActivityViewConstants.newDotSize)
        }
    }

    private func monogram(for id: UUID, size: CGFloat) -> some View {
        Group {
            if let member = model.member(id) {
                Monogram(name: PersonName(member), size: size, textStyle: .caption2)
            } else {
                Circle().fill(Palette.quietFill)
                    .frame(width: size, height: size)
            }
        }
    }

    /// Saving the show for later, or following someone the feed just introduced; nothing when there's nothing to do.
    @ViewBuilder private var trailingAction: some View {
        switch item {
        case .show(let event) where !isTracked(event.showID):
            WatchlistToggle(event: event, library: library)
        case .follow(let event):
            if let suggested {
                Button(model.isMe(event.followedID) ? "Follow Back" : "Follow") {
                    Task { await model.follow(suggested) }
                }
                .buttonStyle(.chip)
                .font(.subheadline.weight(.semibold))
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

/// A bookmark that saves a friend's show to the watchlist, or takes it off, with a tap.
private struct WatchlistToggle: View {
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
            Image(systemName: saved ? ActivityViewConstants.Symbol.saved : ActivityViewConstants.Symbol.save)
                .font(.body.weight(.semibold))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: Metrics.minimumTapTarget, height: Metrics.minimumTapTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .tint(Palette.accent)
        .sensoryFeedback(.success, trigger: saved) { _, now in now }
        .accessibilityLabel(saved ? Text("Remove \(event.showName) from Watchlist") : Text("Add \(event.showName) to Watchlist"))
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
