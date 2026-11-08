import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxNotifications

/// One notification: who, what, when, an unread dot, and the show's poster.
struct NotificationRow: View {
    let notification: AppNotification

    var body: some View {
        HStack(spacing: Metrics.spacingSmall) {
            Circle()
                .fill(Palette.accent)
                .frame(width: NotificationsViewConstants.unreadDotSize, height: NotificationsViewConstants.unreadDotSize)
                .opacity(isNew ? 1 : 0)
            avatar
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(summary)
                Text(notification.createdAt.formatted(.relative(presentation: .named)))
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
            }
            Spacer(minLength: 0)
            if let poster = TmdbImage.poster(notification.showPosterPath, size: .w92) {
                AsyncImage(url: poster) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Rectangle().fill(.quaternary)
                }
                .frame(width: NotificationsViewConstants.posterWidth, height: NotificationsViewConstants.posterHeight)
                .clipShape(.rect(cornerRadius: NotificationsViewConstants.posterCornerRadius, style: .continuous))
                .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(isNew ? Text("New") : Text(verbatim: ""))
    }

    private var isNew: Bool {
        notification.seenAt == nil
    }

    private var avatar: some View {
        Text(verbatim: notification.actorUsername.prefix(1).uppercased())
            .font(.headline)
            .frame(width: NotificationsViewConstants.avatarSize, height: NotificationsViewConstants.avatarSize)
            .background(.quaternary, in: .circle)
            .accessibilityHidden(true)
    }

    private var summary: LocalizedStringKey {
        let actor = notification.actorUsername
        let show = notification.showName ?? ""
        switch notification.kind {
        case .follow:
            return "**@\(actor)** started following you"
        case .showRated:
            guard let rating = notification.rating else { return "**@\(actor)** rated \(show)" }
            let stars = rating.formatted(.number.precision(.fractionLength(NotificationsViewConstants.ratingFractionDigits)))
            return "**@\(actor)** rated \(show) · \(stars)★"
        case .showFinished:
            guard let episodes = notification.episodeCount, episodes > 0 else { return "**@\(actor)** finished \(show)" }
            return "**@\(actor)** finished \(show) · \(episodes) episodes"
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
