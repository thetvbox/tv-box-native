import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// Reports a member for review: a reason, anything else worth knowing, then a thank-you offering to block them, as Threads does.
struct MemberReportSheet: View {
    let member: MemberRoute
    let blocks: BlockList
    let block: () async -> Void
    @State private var reason: MemberReportReason?
    @State private var details = ""
    @State private var isSending = false
    @State private var sent = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if sent {
                    thanks
                } else {
                    form
                }
            }
            .navigationTitle(Text(verbatim: "Report @\(member.username)"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .errorAlert("Couldn't Send", message: blocks.saveError, dismiss: blocks.dismissSaveError)
        }
        .interactiveDismissDisabled(isSending)
        .sensoryFeedback(.success, trigger: sent) { _, sent in sent }
        .accessibilityIdentifier(AccessibilityID.MemberProfile.reportSheet)
    }

    private var form: some View {
        Form {
            Section {
                Picker("Reason", selection: $reason) {
                    ForEach(MemberReportReason.allCases, id: \.self) { reason in
                        Text(reason.title)
                            .tag(Optional(reason))
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                SectionTitle("What's Wrong?")
            }
            Section {
                TextField("Anything else we should know? (Optional)", text: $details, axis: .vertical)
                    .lineLimit(MemberProfileViewConstants.reportMinimumLines...MemberProfileViewConstants.reportMaximumLines)
                    .accessibilityIdentifier(AccessibilityID.MemberProfile.reportDetails)
            } footer: {
                Text("""
                    Reports are private; @\(member.username) isn't told who sent one. Each is reviewed within 24 hours, \
                    and anything that breaks the Terms of Use is removed.
                    """)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .disabled(isSending)
    }

    private var thanks: some View {
        ContentUnavailableView {
            Label("Thanks for Letting Us Know", systemImage: MemberProfileViewConstants.Symbol.reportSent)
                .symbolEffect(.bounce, value: sent)
        } description: {
            if blocks.isBlocked(member.id) {
                Text("Your report will be reviewed within 24 hours.")
            } else {
                Text("Your report will be reviewed within 24 hours. You can also block @\(member.username) so you don't see each other.")
            }
        } actions: {
            if !blocks.isBlocked(member.id) {
                Button(role: .destructive) {
                    Task {
                        await block()
                        if blocks.isBlocked(member.id) { dismiss() }
                    }
                } label: {
                    Label { Text(verbatim: "Block @\(member.username)") } icon: {
                        Image(systemName: MemberProfileViewConstants.Symbol.block)
                    }
                }
                .buttonStyle(.glass)
                .accessibilityIdentifier(AccessibilityID.MemberProfile.reportBlock)
            }
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        if sent {
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm) { dismiss() }
            }
        } else {
            ToolbarItem(placement: .cancellationAction) {
                Button(role: .cancel) { dismiss() }
                    .disabled(isSending)
            }
            ToolbarItem(placement: .confirmationAction) {
                if isSending {
                    ProgressView()
                } else {
                    Button("Send", systemImage: MemberProfileViewConstants.Symbol.send) {
                        Task { await send() }
                    }
                    .buttonStyle(.glassProminent)
                    .disabled(reason == nil)
                    .accessibilityIdentifier(AccessibilityID.MemberProfile.reportSend)
                }
            }
        }
    }

    private func send() async {
        guard let reason else { return }
        isSending = true
        sent = await blocks.report(member.id, reason: reason, details: details)
        isSending = false
    }
}

private extension MemberReportReason {
    var title: LocalizedStringKey {
        switch self {
        case .harassment: "Harassment or bullying"
        case .inappropriate: "Offensive name, list, or profile"
        case .spam: "Spam or a fake account"
        case .other: "Something else"
        }
    }
}

#Preview {
    let environment = PreviewSamples.environment()
    MemberReportSheet(
        member: MemberRoute(id: UUID(), username: "ada"),
        blocks: environment.data.members.blocks(for: PreviewSamples.user.id)
    ) {}
}
