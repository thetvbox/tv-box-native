import SwiftUI
import TVBoxCore
import TVBoxDesignSystem
import TVBoxImport

/// Import Watch History: choose another tracker's export in Files, look over what it brings, then add it in one go.
struct ImportHistoryView: View {
    @State private var model: ImportModel
    @State private var choosingFile = false
    @Environment(\.dismiss) private var dismiss

    init(model: ImportModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Import Watch History")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        CloseButton { dismiss() }
                            .disabled(isImporting)
                    }
                }
                .historyFilePicker(isPresented: $choosingFile) { data in
                    Task { await model.read(data) }
                }
                .errorAlert("Couldn't Import", message: model.saveError, dismiss: model.dismissSaveError)
                .sensoryFeedback(.success, trigger: isFinished) { _, finished in finished }
        }
        .interactiveDismissDisabled(isImporting)
        .accessibilityIdentifier(AccessibilityID.ImportHistory.screen)
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .choosing:
            ImportIntro(problem: nil) { choosingFile = true }
        case let .unreadable(problem):
            ImportIntro(problem: problem) { choosingFile = true }
        case let .matching(shows):
            ProgressView("Finding ^[\(shows) show](inflect: true)…")
                .controlSize(.large)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityIdentifier(AccessibilityID.ImportHistory.progress)
        case let .finished(added, shows):
            finished(added: added, shows: shows)
        case .reviewing, .importing, .failedToSave:
            if let review = model.review {
                ImportReviewList(
                    review: review,
                    isImporting: isImporting,
                    onImport: { Task { await model.save() } },
                    onChooseAnother: chooseAnother
                )
            }
        }
    }

    private func finished(added: Int, shows: Int) -> some View {
        ContentUnavailableView {
            Label("History Imported", systemImage: ImportViewConstants.Symbol.finished)
                .symbolRenderingMode(.multicolor)
        } description: {
            Text("Added ^[\(added) new episode](inflect: true) from ^[\(shows) show](inflect: true). Your profile counts them now.")
                .foregroundStyle(Palette.secondaryText)
        } actions: {
            Button("Done") { dismiss() }
                .prominentActionStyle()
                .controlSize(.large)
                .accessibilityIdentifier(AccessibilityID.ImportHistory.done)
        }
    }

    private func chooseAnother() {
        model.startOver()
        choosingFile = true
    }

    private var isImporting: Bool {
        if case .importing = model.phase { true } else { false }
    }

    private var isFinished: Bool {
        if case .finished = model.phase { true } else { false }
    }
}

#Preview {
    ImportHistoryView(model: PreviewSamples.environment(.ready).data.members.importer(for: PreviewSamples.user.id))
}
