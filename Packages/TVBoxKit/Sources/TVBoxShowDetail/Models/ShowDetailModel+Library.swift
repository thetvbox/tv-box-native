import Foundation
import TVBoxData

extension ShowDetailModel {
    /// Logs a rewatch of the finished show on a day, with an undo.
    public func logRewatch(on date: Date) async {
        guard let show else { return }
        let message = String(localized: "Rewatch logged", bundle: .module)
        report(await library.rewatches.add(show: show.ref, at: date, undoMessage: message), library.rewatches.errorMessage)
    }

    /// Deletes a logged rewatch, with an undo.
    public func deleteRewatch(_ id: UUID) async {
        let message = String(localized: "Rewatch deleted", bundle: .module)
        report(await library.rewatches.remove(id: id, undoMessage: message), library.rewatches.errorMessage)
    }

    /// Adds the show to a list, or takes it off with an undo.
    public func toggleList(_ list: ShowListSummary) async {
        guard let show else { return }
        let message = String(localized: "Removed from \(list.list.name)", bundle: .module)
        let succeeded = await library.lists.toggle(show: show.ref, onList: list.list.id, at: services.now(), undoMessage: message)
        report(succeeded, library.lists.errorMessage)
    }

    /// Makes a new list with the show already on it.
    public func createList(named name: String) async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard let list = await library.lists.create(name: trimmed, description: nil) else {
            report(false, library.lists.errorMessage)
            return
        }
        await toggleList(ShowListSummary(list: list, itemCount: 0))
    }

    /// The member's lists and which of them already hold this show.
    public func loadLists() async {
        listsError = nil
        if library.lists.phase.needsLoad { await library.lists.load() }
        guard library.lists.phase != .failed else {
            listsError = library.lists.errorMessage
            return
        }
        await library.lists.loadMembership(showID: showID)
        listsError = library.lists.errorMessage
    }
}
