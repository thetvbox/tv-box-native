import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem

/// Report a Problem, like Feedback Assistant in miniature: a title and what happened, then a thank-you with a link to the report.
struct ProblemReportSheet: View {
    @State private var model: ProblemReportModel
    @FocusState private var focus: Field?
    @State private var confirmingDiscard = false
    @Environment(\.dismiss) private var dismiss

    init(user: AppUser, backend: any ProblemReportBackend) {
        _model = State(initialValue: ProblemReportModel(
            backend: backend,
            username: user.username,
            appVersion: Bundle.main.object(forInfoDictionaryKey: SettingsViewConstants.versionKey) as? String ?? "",
            device: DeviceDescription.current
        ))
    }

    var body: some View {
        NavigationStack {
            Group {
                if let issue = model.filedIssue {
                    sent(issue)
                } else {
                    form
                }
            }
            .navigationTitle("Report a Problem")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .errorAlert("Couldn't Send", message: model.errorMessage, dismiss: model.dismissError)
            .confirmationDialog("Discard This Report?", isPresented: $confirmingDiscard, titleVisibility: .visible) {
                Button("Discard Report", role: .destructive) { dismiss() }
                    .accessibilityIdentifier(AccessibilityID.Settings.reportDiscard)
            }
        }
        .interactiveDismissDisabled(model.isSending || hasDraft)
        .sensoryFeedback(.success, trigger: model.filedIssue) { _, issue in issue != nil }
        .accessibilityIdentifier(AccessibilityID.Settings.reportSheet)
    }

    private var form: some View {
        Form {
            Section {
                TextField("Title", text: $model.title)
                    .focused($focus, equals: .title)
                    .submitLabel(.next)
                    .onSubmit { focus = .details }
                    .accessibilityIdentifier(AccessibilityID.Settings.reportTitle)
                TextField("What happened, and what did you expect?", text: $model.details, axis: .vertical)
                    .lineLimit(SettingsViewConstants.reportMinimumLines...SettingsViewConstants.reportMaximumLines)
                    .focused($focus, equals: .details)
                    .accessibilityIdentifier(AccessibilityID.Settings.reportDetails)
            } footer: {
                Text("""
                    Filed as a public issue on TV Box's GitHub page, with your username, the TV Box version, and your \
                    iPhone's model and iOS version, so leave out anything personal.
                    """)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .disabled(model.isSending)
        .onAppear { focus = .title }
    }

    private func sent(_ issue: URL) -> some View {
        ContentUnavailableView {
            Label("Thanks for Reporting", systemImage: SettingsViewConstants.reportSentSymbol)
                .symbolEffect(.bounce, value: issue)
        } description: {
            Text("Your report is filed, and you can follow it on GitHub.")
                .foregroundStyle(Palette.secondaryText)
        } actions: {
            Link("View Report", destination: issue)
                .secondaryActionStyle()
                .accessibilityIdentifier(AccessibilityID.Settings.reportLink)
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        if model.filedIssue == nil {
            ToolbarItem(placement: .cancellationAction) {
                CancelButton {
                    if hasDraft { confirmingDiscard = true } else { dismiss() }
                }
                .disabled(model.isSending)
                .accessibilityIdentifier(AccessibilityID.Settings.reportCancel)
            }
            ToolbarItem(placement: .confirmationAction) {
                if model.isSending {
                    ProgressView()
                } else {
                    Button("Send", systemImage: SettingsViewConstants.sendSymbol) {
                        Task { await model.send() }
                    }
                    .prominentActionStyle()
                    .disabled(!model.canSend)
                    .accessibilityIdentifier(AccessibilityID.Settings.reportSend)
                }
            }
        } else {
            ToolbarItem(placement: .confirmationAction) {
                ConfirmButton { dismiss() }
            }
        }
    }

    /// Words typed into either field and not sent yet, which closing the sheet would lose.
    private var hasDraft: Bool {
        guard model.filedIssue == nil else { return false }
        return [model.title, model.details].contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private enum Field {
        case title
        case details
    }
}

#Preview {
    ProblemReportSheet(user: PreviewSamples.user, backend: OfflineProblemReportBackend())
}
