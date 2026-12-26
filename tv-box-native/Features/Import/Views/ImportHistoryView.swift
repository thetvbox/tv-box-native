import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxImport

/// Import: a poster, a screenshot, or a file goes in, TV Box finds the shows in it, and one tap adds them.
struct ImportHistoryView: View {
    @State private var model: ImportModel
    @State private var choosingFile = false
    @State private var scanning = false
    @State private var finding: Finding?
    /// What's being read, stopped when Import closes.
    @State private var reading: Task<Void, Never>?
    @Environment(\.appRoutes) private var routes
    @Environment(\.dismiss) private var dismiss
    /// What another app shared, read as soon as Import opens.
    private let files: [URL]

    init(model: ImportModel, files: [URL] = []) {
        self.files = files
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
                    if model.review != nil {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Start Over", action: model.startOver)
                                .disabled(isImporting)
                                .accessibilityIdentifier(AccessibilityID.ImportHistory.chooseAnother)
                        }
                    }
                }
                .historyFilePicker(isPresented: $choosingFile, onPick: read)
                .documentScanner(isPresented: $scanning) { pages in read(pages.map(ImportInput.image)) }
                .sheet(item: $finding) { finding in
                    FindShowSheet(model: model, missing: finding.missing) { show in pick(show, for: finding) }
                }
                .errorAlert("Couldn't Import", message: model.saveError, dismiss: model.dismissSaveError)
                .errorAlert("Couldn't Load", message: finding == nil ? model.problem : nil, dismiss: model.dismissProblem)
                .task {
                    guard !files.isEmpty, case .choosing = model.phase else { return }
                    await model.read(await BroughtFiles.read(files))
                }
                .sensoryFeedback(.success, trigger: isFinished) { _, finished in finished }
        }
        .onDisappear { reading?.cancel() }
        // A swipe down, or a tapped push, can't throw away a review; Close still can.
        .interactiveDismissDisabled(model.review != nil)
        .onChange(of: model.review != nil) { _, holdsWork in routes?.importHoldsWork = holdsWork }
        .accessibilityIdentifier(AccessibilityID.ImportHistory.screen)
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .choosing:
            intro(problem: nil)
        case let .unreadable(problem):
            intro(problem: problem)
        case let .reading(found):
            ImportReadingView(found: found, pictures: model.pictures, isIntelligent: model.isIntelligent)
        case let .finished(outcome):
            ImportFinishedView(outcome: outcome, onAddMore: model.startOver) { dismiss() }
        case .reviewing, .importing, .failedToSave:
            if let review = model.review { reviewing(review) }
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

    /// One show gets the whole screen; more than one are listed.
    @ViewBuilder private func reviewing(_ review: ImportReview) -> some View {
        if let show = review.only {
            ImportShowcase(model: model, show: show, isImporting: isImporting) { finding = .instead(show) }
        } else {
            ImportReviewList(model: model, review: review, isImporting: isImporting) { finding = $0.map(Finding.missing) ?? .another }
        }
    }

    private func pick(_ show: ShowRef, for finding: Finding) {
        Task {
            if case let .instead(wrong) = finding {
                await model.choose(show, for: wrong)
            } else {
                await model.add(show, for: finding.missing)
            }
        }
    }

    private func read(_ inputs: [ImportInput]) {
        reading?.cancel()
        reading = Task { await model.read(inputs) }
    }

    private var isImporting: Bool {
        if case .importing = model.phase { true } else { false }
    }

    private var isFinished: Bool {
        if case .finished = model.phase { true } else { false }
    }
}

/// What a search by name is for: a name TMDB didn't have, one more show, or the right show in place of a wrong one.
private enum Finding: Identifiable {
    case missing(MissingShow)
    case another
    case instead(ReviewedShow)

    var missing: MissingShow? {
        if case let .missing(name) = self { name } else { nil }
    }

    var id: String {
        switch self {
        case let .missing(name): name.id
        case .another: ""
        case let .instead(show): String(show.id)
        }
    }
}

#Preview {
    ImportHistoryView(model: PreviewSamples.importer)
}
