import SwiftUI
import TVBoxActivity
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
            .accessibilityElement(children: .combine)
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
                    .accessibilityLabel(Text("New"))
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
            let followed = Text(name(of: event.followedID, fallback: event.followedUsername)).fontWeight(.semibold)
            return Text("\(who) followed \(followed)")
        }
    }

    private var actorUsername: String? {
        switch item {
        case .show(let event): event.username
        case .follow(let event): event.followerUsername
        }
    }

    /// The stars given and the episodes a finish took, when there are any, then when.
    private var detail: Text {
        var line = item.isUndated ? Text("A while ago") : Text(item.at, format: .relative(presentation: .named))
        guard case .show(let event) = item else { return line }
        if let episodes = event.episodeCount {
            line = Text("^[\(episodes) episode](inflect: true) · \(line)")
        }
        if let rating = event.rating {
            let stars = Text("\(Image(systemName: ShowsViewConstants.Symbol.star)) \(rating, format: .number)")
                .foregroundStyle(Palette.accent)
                .accessibilityLabel(Text("\(rating, format: .number) stars"))
            line = Text("\(stars) · \(line)")
        }
        return line
    }

    /// "You" for the member, otherwise the person's name.
    private func name(of id: UUID, fallback: String?) -> String {
        if model.isMe(id) { return String(localized: "You") }
        if let member = model.member(id) { return PersonName(member).full }
        return fallback.map { "@\($0)" } ?? String(localized: "Someone")
    }
}

/// The long-press actions on someone's activity: open the show, their profile, their diary of the show, and follow or unfollow.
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
