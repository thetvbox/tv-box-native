import SwiftUI
import TVBoxIntents
import WidgetKit

/// Continue Watching: the next episode of each show in progress, marked watched with one tap, on the Home Screen and Lock Screen.
struct ContinueWatchingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: IntentsConstants.continueWatchingKind, provider: UpNextProvider()) { entry in
            ContinueWatchingView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("Continue Watching")
        .description("The next episode of each show you're watching. Tap the check to mark it watched.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

/// Picks the layout for the widget's size, or says why there's nothing to show.
struct ContinueWatchingView: View {
    let snapshot: UpNextSnapshot
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if let top = snapshot.episodes.first {
                switch family {
                case .systemSmall: SmallUpNextView(episode: top)
                case .systemMedium: UpNextListView(episodes: Array(snapshot.episodes.prefix(WidgetConstants.mediumRows)))
                case .systemLarge: UpNextListView(episodes: Array(snapshot.episodes.prefix(WidgetConstants.largeRows)))
                case .accessoryCircular: CircularUpNextView(episode: top)
                case .accessoryInline: Text(verbatim: "\(top.showName) · \(top.code)")
                default: RectangularUpNextView(episode: top)
                }
            } else {
                EmptyUpNextView(isSignedIn: snapshot.isSignedIn)
            }
        }
        .widgetURL(snapshot.episodes.first.flatMap { family == .systemSmall || family.isAccessory ? GlanceLink.url(for: $0.show) : nil })
    }
}

extension WidgetFamily {
    var isAccessory: Bool {
        self == .accessoryCircular || self == .accessoryRectangular || self == .accessoryInline
    }
}

#Preview(as: .systemSmall) {
    ContinueWatchingWidget()
} timeline: {
    UpNextEntry(date: .now, snapshot: .placeholder)
}

#Preview(as: .systemMedium) {
    ContinueWatchingWidget()
} timeline: {
    UpNextEntry(date: .now, snapshot: .placeholder)
    UpNextEntry(date: .now, snapshot: .empty)
}

#Preview(as: .accessoryRectangular) {
    ContinueWatchingWidget()
} timeline: {
    UpNextEntry(date: .now, snapshot: .placeholder)
}

#Preview(as: .systemLarge) {
    ContinueWatchingWidget()
} timeline: {
    UpNextEntry(date: .now, snapshot: .placeholder)
}

#Preview(as: .accessoryCircular) {
    ContinueWatchingWidget()
} timeline: {
    UpNextEntry(date: .now, snapshot: .placeholder)
}

#Preview(as: .accessoryInline) {
    ContinueWatchingWidget()
} timeline: {
    UpNextEntry(date: .now, snapshot: .placeholder)
}
