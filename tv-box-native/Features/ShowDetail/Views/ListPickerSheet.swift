import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The member's lists with a check on each one holding the show; tapping adds or removes it, and New List makes one.
struct ListPickerSheet: View {
    let model: ShowDetailModel
    @State private var naming = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(model.lists, id: \.list.id) { summary in
                Button {
                    Task { await model.toggleList(summary) }
                } label: {
                    row(summary)
                }
                .accessibilityAddTraits(model.isOnList(summary.list.id) ? .isSelected : [])
                .disabled(model.listsError != nil)
                .solidListRow()
            }
            .overlay {
                if let message = model.listsError {
                    LoadFailureView(title: "Couldn't Load Your Lists", message: message, retryID: AccessibilityID.ShowDetail.retryLists) {
                        await model.loadLists()
                    }
                    .background(.background)
                } else if model.lists.isEmpty {
                    EmptyState(
                        "No Lists Yet",
                        systemImage: ShowDetailViewConstants.Symbol.emptyLists,
                        description: Text("Make a list to group shows your way.")
                    )
                }
            }
            .sensoryFeedback(.selection, trigger: model.lists.map(\.itemCount))
            .navigationTitle("Add to List")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    CloseButton { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("New List", systemImage: ShowDetailViewConstants.Symbol.newList) { naming = true }
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.newList)
                }
            }
            // Shown here because the page's own alert can't appear over this sheet.
            .errorAlert(message: model.errorMessage, dismiss: model.dismissError)
            .newListAlert(isPresented: $naming) { await model.createList(named: $0) }
        }
        .presentationDetents([.medium, .large])
    }

    private func row(_ summary: ShowListSummary) -> some View {
        ListRow(summary: summary, coverSize: .w92) {
            let isOn = model.isOnList(summary.list.id)
            Image(systemName: isOn ? ShowDetailViewConstants.Symbol.checked : ShowDetailViewConstants.Symbol.unchecked)
                .font(.title3)
                .foregroundStyle(isOn ? Palette.accent : Palette.secondaryText)
                .contentTransition(.symbolEffect(.replace))
                .accessibilityHidden(true)
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    ListPickerSheet(model: model)
        .task { await model.load() }
}
