import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxNotifications

/// One notification: who, what, when, an unread dot, and the show's poster; at the largest text sizes the words get the full width.
struct NotificationRow: View {
    let notification: AppNotification

    var body: some View {
        AdaptiveStack {
            HStack(spacing: Metrics.spacingSmall) {
                Circle()
                    .fill(Palette.accent)
                    .frame(width: NotificationsViewConstants.unreadDotSize, height: NotificationsViewConstants.unreadDotSize)
                    .opacity(isNew ? 1 : 0)
                Monogram(name: PersonName(username: notification.actorUsername), size: PeopleViewConstants.rowMonogramSize)
                    .overlay(alignment: .bottomTrailing) { KindBadge(kind: notification.kind) }
            }
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(summary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(spokenSummary)
                Text(notification.createdAt.formatted(.relative(presentation: .named)))
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if notification.showID != nil {
                PosterImage(path: notification.showPosterPath, size: .w92, compact: true)
                    .frame(width: NotificationsViewConstants.posterWidth)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(isNew ? Text("New") : Text(verbatim: ""))
    }

    private var isNew: Bool {
        notification.seenAt == nil
    }

    private var summary: LocalizedStringKey {
        let actor = notification.actorUsername
        let show = notification.showName ?? ""
        switch notification.kind {
        case .follow:
            return "**@\(actor)** started following you"
        case .followRequest:
            return "**@\(actor)** wants to follow you"
        case .followAccepted:
            return "**@\(actor)** let you follow them"
        case .showRated:
            guard let rating = notification.rating else { return "**@\(actor)** rated \(show)" }
            let stars = rating.formatted(.number.precision(.fractionLength(NotificationsViewConstants.ratingFractionDigits)))
            return "**@\(actor)** rated \(show) · \(stars)★"
        case .showFinished:
            guard let episodes = notification.episodeCount, episodes > 0 else { return "**@\(actor)** finished \(show)" }
            return "**@\(actor)** finished \(show) · ^[\(episodes) episode](inflect: true)"
        }
    }

    /// The summary as VoiceOver should say it, with the rating in words rather than a star glyph.
    private var spokenSummary: Text {
        guard notification.kind == .showRated, let rating = notification.rating else { return Text(summary) }
        return Text("@\(notification.actorUsername) rated \(notification.showName ?? ""), \(Text.stars(rating))")
    }
}

/// What happened as a small coloured symbol on the person's corner, so a kind of news is known at a glance.
private struct KindBadge: View {
    let kind: AppNotification.Kind

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: NotificationsViewConstants.kindSymbolSize, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: NotificationsViewConstants.kindBadgeSize, height: NotificationsViewConstants.kindBadgeSize)
            .background(tint, in: .circle)
            .overlay { Circle().stroke(Palette.card, lineWidth: NotificationsViewConstants.kindRing) }
            .offset(x: Metrics.spacingTiny, y: Metrics.spacingTiny)
            .accessibilityHidden(true)
    }

    private var symbol: String {
        switch kind {
        case .follow: NotificationsViewConstants.Symbol.follow
        case .followRequest: NotificationsViewConstants.Symbol.request
        case .followAccepted: NotificationsViewConstants.Symbol.accepted
        case .showRated: NotificationsViewConstants.Symbol.rated
        case .showFinished: NotificationsViewConstants.Symbol.finished
        }
    }

    private var tint: Color {
        switch kind {
        case .follow, .followRequest, .followAccepted: .blue
        case .showRated: .orange
        case .showFinished: .green
        }
    }
}

#Preview {
    List {
        NotificationRow(notification: AppNotification(
            id: UUID(), userID: UUID(), actorID: UUID(), actorUsername: "ada", kind: .showFinished,
            showName: "Severance", episodeCount: 19, createdAt: .now
        ))
    }
}
