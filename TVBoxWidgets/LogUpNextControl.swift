import AppIntents
import SwiftUI
import TVBoxIntents
import WidgetKit

/// A Control Center, Lock Screen, and Action button control that marks the episode at the top of Up Next watched.
struct LogUpNextControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: IntentsConstants.logNextControlKind, provider: UpNextControlProvider()) { top in
            ControlWidgetButton(action: LogUpNextIntent()) {
                let title = top.map { "\($0.showName) \($0.code)" } ?? String(localized: "Log Up Next")
                Label(title, systemImage: WidgetConstants.Symbol.logUpNext)
            }
        }
        .displayName("Log Up Next")
        .description("Marks the episode at the top of Up Next as watched.")
    }
}

/// The episode the control would mark, read from what the app last wrote.
struct UpNextControlProvider: ControlValueProvider {
    var previewValue: WaitingEpisode? {
        UpNextSnapshot.placeholder.episodes.first
    }

    func currentValue() async throws -> WaitingEpisode? {
        UpNextStore().load().episodes.first
    }
}
