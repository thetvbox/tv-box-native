import SwiftUI
import TVBoxCore
import TVBoxDesignSystem
import TVBoxImport

/// Import: bring anything that lists what was watched, watch TV Box find the shows, look them over, then add them in one go.
struct ImportHistoryView: View {
    @State private var model: ImportModel
    @State private var choosingFile = false
    @State private var scanning = false
    @Environment(\.dismiss) private var dismiss

    init(model: ImportModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Import")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        CloseButton { dismiss() }
                            .disabled(isImporting)
                    }
                }
                .historyFilePicker(isPresented: $choosingFile, onPick: read)
                .documentScanner(isPresented: $scanning) { pages in read(pages.map(ImportInput.image)) }
                .errorAlert("Couldn't Import", message: model.saveError, dismiss: model.dismissSaveError)
                .sensoryFeedback(.success, trigger: isFinished) { _, finished in finished }
        }
        .interactiveDismissDisabled(isImporting)
        .accessibilityIdentifier(AccessibilityID.ImportHistory.screen)
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .choosing:
            intro(problem: nil)
        case let .unreadable(problem):
            intro(problem: problem)
        case let .reading(found):
            ImportReadingView(found: found, isIntelligent: model.isIntelligent)
        case let .finished(added, shows):
            finished(added: added, shows: shows)
        case .reviewing, .importing, .failedToSave:
            if let review = model.review {
                ImportReviewList(review: review, isImporting: isImporting, actions: actions)
            }
        }
    }

    private func intro(problem: ImportError?) -> some View {
        ImportIntro(
            problem: problem,
            isIntelligent: model.isIntelligent,
            onChooseFile: { choosingFile = true },
            onRead: read,
            onScan: { scanning = true }
        )
    }

    private var actions: ImportReviewActions {
        ImportReviewActions(
            save: { choice in Task { await model.save(undated: choice) } },
            chooseAnother: chooseAnother,
            choose: { other, show in Task { await model.choose(other, for: show) } },
            confirm: { show in model.confirm(show) },
            addAll: { show in Task { await model.addAllEpisodes(of: show) } },
            remove: { show in model.remove(show) }
        )
    }

    private func read(_ inputs: [ImportInput]) {
        guard !inputs.isEmpty else { return }
        Task { await model.read(inputs) }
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
