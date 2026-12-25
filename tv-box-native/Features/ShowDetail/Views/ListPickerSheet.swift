import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The member's lists with a check on each one holding the show; tapping adds or removes it, and New List makes one.
struct ListPickerSheet: View {
    let model: ShowDetailModel
    @State private var naming = false
    @State private var newName = ""
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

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
                    ContentUnavailableView {
                        Label("Couldn't Load Your Lists", systemImage: AppSymbols.warning)
                    } description: {
                        Text(message)
                            .foregroundStyle(Palette.secondaryText)
                    } actions: {
                        Button("Try Again") { Task { await model.loadLists() } }
                            .secondaryActionStyle()
                            .accessibilityIdentifier(AccessibilityID.ShowDetail.retryLists)
                    }
                    .background(.background)
                } else if model.lists.isEmpty {
                    ContentUnavailableView(
                        "No Lists Yet",
                        systemImage: ShowDetailViewConstants.Symbol.emptyLists,
                        description: Text("Make a list to group shows your way.")
                            .foregroundStyle(Palette.secondaryText)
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
                    Button("New List", systemImage: ShowDetailViewConstants.Symbol.newList) {
                        newName = ""
                        naming = true
                    }
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.newList)
                }
            }
            // Shown here because the page's own alert can't appear over this sheet.
            .errorAlert(message: model.errorMessage, dismiss: model.dismissError)
            .alert("New List", isPresented: $naming) {
                TextField("Name", text: $newName)
                Button("Cancel", role: .cancel) {}
                Button("Create") {
                    Task { await model.createList(named: newName) }
                }
                .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func row(_ summary: ShowListSummary) -> some View {
        HStack(spacing: Metrics.spacingSmall) {
            // The largest text needs the cover's room to keep the name's words whole.
            if !typeSize.isAccessibilitySize { cover(summary) }
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(summary.list.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.primary)
                Text("^[\(summary.itemCount) show](inflect: true)")
                    .font(.subheadline)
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

    /// A poster-shaped frame the collage fills, so every list's cover is the same size.
    private func cover(_ summary: ShowListSummary) -> some View {
        Color.clear
            .aspectRatio(ShowsViewConstants.posterAspectRatio, contentMode: .fit)
            .overlay { PosterCollage(paths: summary.coverPosterPaths, size: .w92) }
            .frame(width: ShowDetailViewConstants.listCoverWidth)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    ListPickerSheet(model: model)
    .task { await model.load() }
}
