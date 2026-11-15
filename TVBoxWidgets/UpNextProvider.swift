import TVBoxIntents
import WidgetKit

/// One moment of the widgets: the snapshot the app last wrote.
struct UpNextEntry: TimelineEntry {
    let date: Date
    let snapshot: UpNextSnapshot
}

/// Reads what the app last wrote to the App Group; the app reloads the widgets whenever Up Next changes, so one entry lasts.
struct UpNextProvider: TimelineProvider {
    private let store = UpNextStore()

    func placeholder(in context: Context) -> UpNextEntry {
        UpNextEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (UpNextEntry) -> Void) {
        let saved = store.load()
        completion(UpNextEntry(date: .now, snapshot: context.isPreview && saved.episodes.isEmpty ? .placeholder : saved))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<UpNextEntry>) -> Void) {
        completion(Timeline(entries: [UpNextEntry(date: .now, snapshot: store.load())], policy: .never))
    }
}

extension UpNextSnapshot {
    /// What the widget gallery shows before the app has written anything.
    static let placeholder = UpNextSnapshot(
        episodes: [
            WaitingEpisode(
                showID: 0,
                showName: "Severance",
                posterPath: nil,
                season: WidgetConstants.Sample.season,
                number: WidgetConstants.Sample.number,
                title: "Trojan's Horse",
                isNew: true,
                watched: WidgetConstants.Sample.watched,
                total: WidgetConstants.Sample.total
            )
        ],
        isSignedIn: true,
        updated: .now
    )
}
