import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// One thing someone did: their monogram, a sentence, when, and the show's poster, with a blue dot until it has been seen.
struct ActivityRow: View {
    let item: ActivityFeedItem
    let model: ActivityModel

    var body: some View {
        NavigationLink(value: destination) {
            HStack(spacing: Metrics.spacingSmall) {
                monogram
                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                    sentence
                        .font(.subheadline)
                    detail
                        .font(.footnote)
                        .foregroundStyle(Palette.secondaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if case .show(let event) = item {
                    PosterImage(path: event.showPosterPath, size: .w154, compact: true)
                        .frame(width: ActivityViewConstants.rowPosterWidth)
                        .zoomSource(zoomID)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spoken)
        }
        .accessibilityIdentifier(AccessibilityID.Activity.row(item.id))
        .contextMenu { ActivityPersonMenu(item: item, model: model) }
    }

    private var actor: Member? {
        model.member(item.actorID)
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

    private var monogram: some View {
        Group {
            if let actor {
                Monogram(name: PersonName(actor), size: ActivityViewConstants.rowMonogramSize, textStyle: .footnote)
            } else {
                Circle().fill(Palette.secondaryFill)
                    .frame(width: ActivityViewConstants.rowMonogramSize, height: ActivityViewConstants.rowMonogramSize)
            }
        }
        .overlay(alignment: .topLeading) {
            if model.isNew(item) {
                Circle()
                    .fill(Palette.accent)
                    .frame(width: ActivityViewConstants.newDotSize, height: ActivityViewConstants.newDotSize)
            }
        }
    }

    /// "Ada finished The Bear", with the names in bold.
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

    /// The stars given and the episodes a finish took, when there are any, then when.
    private var detail: Text {
        var line = when
        guard case .show(let event) = item else { return line }
        if let episodes = event.episodeCount {
            line = Text("^[\(episodes) episode](inflect: true) · \(line)")
        }
        if let rating = event.rating {
            let stars = Text("\(Image(systemName: ShowsViewConstants.Symbol.star)) \(rating, format: .number)")
                .foregroundStyle(Palette.accent)
            line = Text("\(stars) · \(line)")
        }
        return line
    }

    /// "You" for the member, or "you" when they were followed, otherwise the person's name.
    private func name(of id: UUID, fallback: String?, asObject: Bool = false) -> String {
        if model.isMe(id) { return asObject ? String(localized: "you") : String(localized: "You") }
        if let member = model.member(id) { return PersonName(member).full }
        return fallback.map { "@\($0)" } ?? String(localized: "Someone")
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
    @Previewable @State var model = AppEnvironment(mode: .uiTest(.watching)).data.members.activity(for: AppUser.sample().id)
    NavigationStack {
        List {
            ForEach(model.days.flatMap(\.items)) { item in
                ActivityRow(item: item, model: model)
            }
        }
    }
    .task { await model.load() }
}

#Preview("Long-press menus") {
    @Previewable @State var model = AppEnvironment(mode: .uiTest(.watching)).data.members.activity(for: AppUser.sample().id)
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
