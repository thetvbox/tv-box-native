import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The member's lists with a check on each one holding the show; tapping adds or removes it, and New List makes one.
struct ListPickerSheet: View {
    let model: ShowDetailModel
    @State private var naming = false
    @State private var newName = ""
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
            }
            .overlay {
                if let message = model.listsError {
                    ContentUnavailableView {
                        Label("Couldn't Load Your Lists", systemImage: AppSymbols.warning)
                    } description: {
                        Text(message)
                    } actions: {
                        Button("Try Again") { Task { await model.loadLists() } }
                            .buttonStyle(.glass)
                            .accessibilityIdentifier(AccessibilityID.ShowDetail.retryLists)
                    }
                    .background(.background)
                } else if model.lists.isEmpty {
                    ContentUnavailableView(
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
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("New List", systemImage: ShowDetailViewConstants.Symbol.newList) {
                        newName = ""
                        naming = true
                    }
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.newList)
                }
            }
            .alert("Couldn't Save", isPresented: errorShown, presenting: model.errorMessage) { _ in
                Button("OK", role: .cancel) {}
            } message: { message in
                Text(message)
            }
            .alert("New List", isPresented: $naming) {
                TextField("Name", text: $newName)
                Button("Cancel", role: .cancel) {}
                Button("Create") {
                    Task { await model.createList(named: newName) }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    /// Failed changes show here, since the page's own alert can't appear over this sheet.
    private var errorShown: Binding<Bool> {
        Binding(get: { model.errorMessage != nil }, set: { shown in if !shown { model.dismissError() } })
    }

    private func row(_ summary: ShowListSummary) -> some View {
        HStack(spacing: Metrics.spacingSmall) {
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(summary.list.name)
                    .foregroundStyle(Color.primary)
                Text("^[\(summary.itemCount) show](inflect: true)")
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            let isOn = model.isOnList(summary.list.id)
            Image(systemName: isOn ? ShowDetailViewConstants.Symbol.listChecked : ShowDetailViewConstants.Symbol.listUnchecked)
                .font(.title3)
                .foregroundStyle(isOn ? Palette.accent : Palette.secondaryText)
                .contentTransition(.symbolEffect(.replace))
                .accessibilityHidden(true)
        }
    }
}

#Preview {
    @Previewable @State var model = ShowDetailModel(
        showID: OfflineConstants.Watching.severance,
        user: AppUser.sample(),
        library: AppEnvironment(mode: .uiTest(.watching)).data.members.library(for: AppUser.sample().id),
        services: AppEnvironment(mode: .uiTest(.watching)).data.showDetail
    )
    ListPickerSheet(model: model)
    .task { await model.load() }
}
