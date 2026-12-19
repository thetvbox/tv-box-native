import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// The list's shows with grab handles, like editing a playlist in Music; Done saves the new order.
struct ReorderListSheet: View {
    let name: String
    let save: ([Int]) -> Void
    @State private var items: [ShowListItem]
    @Environment(\.dismiss) private var dismiss

    init(name: String, items: [ShowListItem], save: @escaping ([Int]) -> Void) {
        self.name = name
        self.save = save
        _items = State(initialValue: items)
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(items) { item in
                    HStack(spacing: Metrics.spacingSmall) {
                        PosterImage(path: item.showPosterPath)
                            .frame(width: ListDetailViewConstants.reorderPosterWidth)
                            .accessibilityHidden(true)
                        Text(item.showName)
                            .font(.body.weight(.medium))
                    }
                }
                .onMove { from, to in items.move(fromOffsets: from, toOffset: to) }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle(Text("Reorder \(name)"))
            .navigationBarTitleDisplayMode(.inline)
            .accessibilityIdentifier(AccessibilityID.ListDetail.reorderSheet)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    CloseButton { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    ConfirmButton(Text("Done")) {
                        save(items.map(\.showID))
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    let shows = [ShowRef(id: 1, name: "Severance", posterPath: nil), ShowRef(id: 2, name: "Andor", posterPath: nil)]
    ReorderListSheet(name: "Weekend Binges", items: shows.map { ShowListItem.draft(listID: UUID(), show: $0, at: .now) }) { _ in }
}
