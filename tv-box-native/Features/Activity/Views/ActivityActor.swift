import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// Whoever did something in the feed, by face: their monogram, or a plain circle for someone the member list doesn't know yet.
struct ActorMonogram: View {
    let id: UUID?
    let model: ActivityModel
    let size: CGFloat

    var body: some View {
        if let id, let member = model.member(id) {
            Monogram(name: PersonName(member), size: size)
        } else {
            Circle().fill(Palette.quietFill)
                .frame(width: size, height: size)
        }
    }
}

extension ActivityModel {
    /// "You" for the member, or "you" when they're the one followed, otherwise the person's name, @username, or "Someone".
    func displayName(of id: UUID?, fallback: String?, asObject: Bool = false) -> String {
        if let id, isMe(id) { return asObject ? String(localized: "you") : String(localized: "You") }
        if let id, let member = member(id) { return PersonName(member).full }
        return fallback.map { "@\($0)" } ?? String(localized: "Someone")
    }
}

extension ActivityFeedItem {
    /// Whoever did it, for when the member list doesn't know them yet.
    var actorUsername: String? {
        switch self {
        case .show(let event): event.username
        case .follow(let event): event.followerUsername
        }
    }

    /// "2 hours ago", or "A while ago" when the day it happened isn't known.
    var relativeWhen: Text {
        isUndated ? Text("A while ago") : Text(at, format: .relative(presentation: .named))
    }
}

#Preview {
    ActorMonogram(id: PreviewSamples.user.id, model: PreviewSamples.activity, size: ActivityViewConstants.rowMonogramSize)
}
