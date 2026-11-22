import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem

/// Report a Problem, like Feedback Assistant in miniature: a title and what happened, then a thank-you with a link to the report.
struct ProblemReportSheet: View {
    @State private var model: ProblemReportModel
    @FocusState private var focus: Field?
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
        }
        .interactiveDismissDisabled(model.isSending || (model.filedIssue == nil && !model.details.isEmpty))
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
                Text("Sent with your username, the TV Box version, and your iPhone's model and iOS version.")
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
        } actions: {
            Link("View Report", destination: issue)
                .buttonStyle(.glass)
                .accessibilityIdentifier(AccessibilityID.Settings.reportLink)
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        if model.filedIssue == nil {
            ToolbarItem(placement: .cancellationAction) {
                Button(role: .cancel) { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                if model.isSending {
                    ProgressView()
                } else {
                    Button("Send", systemImage: SettingsViewConstants.sendSymbol) {
                        Task { await model.send() }
                    }
                    .buttonStyle(.glassProminent)
                    .disabled(!model.canSend)
                    .accessibilityIdentifier(AccessibilityID.Settings.reportSend)
                }
            }
        } else {
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm) { dismiss() }
            }
        }
    }

    private enum Field {
        case title
        case details
    }
}

#Preview {
    ProblemReportSheet(user: PreviewSamples.user, backend: OfflineProblemReportBackend())
}
