import EventKit
import EventKitUI
import SwiftUI
import TVBoxData
import TVBoxHome

/// Apple's own New Event sheet, filled in for an episode's air day; it runs outside the app, so no calendar access is asked for.
struct CalendarEventEditor: UIViewControllerRepresentable {
    let airing: UpcomingEpisode
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let event = EKEvent(eventStore: store)
        let episode = airing.episode
        event.title = String(localized: "\(airing.showName) S\(episode.seasonNumber), E\(episode.episodeNumber)")
        event.isAllDay = true
        event.startDate = airing.day
        event.endDate = airing.day
        event.notes = String(localized: "New episode of \(airing.showName), from TV Box")
        let editor = EKEventEditViewController()
        editor.eventStore = store
        editor.event = event
        editor.editViewDelegate = context.coordinator
        return editor
    }

    func updateUIViewController(_ controller: EKEventEditViewController, context: Context) {
        context.coordinator.dismiss = dismiss
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(dismiss: dismiss)
    }

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        var dismiss: DismissAction

        init(dismiss: DismissAction) {
            self.dismiss = dismiss
        }

        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            dismiss()
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    VStack {
        if let airing = model.sections.upcoming.first { CalendarEventEditor(airing: airing) }
    }
    .task { await model.load() }
}
