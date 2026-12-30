import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// Who can see what you watch, whether searching finds you, and who you've blocked, with Apple Music's own two choices.
struct SharingSettingsView: View {
    let user: AppUser
    let members: MemberCache
    @State private var confirmingAnyone = false

    private var model: PrivacyModel { members.privacy(for: user.id) }

    var body: some View {
        let failure = LoadFailureView(
            title: "Couldn't Load Your Choices", message: model.errorMessage, retryID: AccessibilityID.Settings.retrySharing
        ) {
            await model.load()
        }
        PhasedContent(phase: model.phase, failure: failure) { form }
            .navigationTitle("Who Sees What You Watch")
            .readableContentWidth()
            .navigationBarTitleDisplayMode(.inline)
            .task { await model.load() }
            .errorAlert(message: model.phase == .loaded ? model.errorMessage : nil, dismiss: model.dismissError)
            .sensoryFeedback(.selection, trigger: model.privacy)
    }

    private var form: some View {
        Form {
            Section {
                choice(
                    "People You Approve", detail: "Anyone else can only ask to follow you.",
                    isOn: !model.privacy.isOpen, id: AccessibilityID.Settings.approvedOnly
                ) {
                    Task { await model.change { $0.isOpen = false } }
                }
                choice(
                    "Anyone on TV Box", detail: "Any member can open your profile and follow you.",
                    isOn: model.privacy.isOpen, id: AccessibilityID.Settings.anyone
                ) {
                    confirmingAnyone = true
                }
                .confirmationDialog("Let Anyone See What You Watch?", isPresented: $confirmingAnyone, titleVisibility: .visible) {
                    Button("Let Anyone See") { Task { await model.change { $0.isOpen = true } } }
                        .accessibilityIdentifier(AccessibilityID.Settings.confirmAnyone)
                } message: {
                    Text("Your shows, ratings, and lists open to every member. You can change this at any time.")
                }
            } header: {
                SectionTitle("Who Can See It")
            } footer: {
                Text("People who follow you now keep seeing it. You can remove them from your followers.")
                    .foregroundStyle(Palette.secondaryText)
            }
            Section {
                Toggle(isOn: Binding(
                    get: { model.privacy.isFindable }, set: { on in Task { await model.change { $0.isFindable = on } } }
                )) {
                    SettingsLabel("Let People Find Me", symbol: SettingsViewConstants.Symbol.findable, tint: .gray)
                }
                .accessibilityIdentifier(AccessibilityID.Settings.findable)
            } footer: {
                Text("People find you by name or username. When it's off, only your link or code leads to you.")
                    .foregroundStyle(Palette.secondaryText)
            }
            Section {
                NavigationLink {
                    BlockedMembersView(
                        blocks: members.blocks(for: user.id), directory: members.directory(for: user.id),
                        activity: members.activity(for: user.id)
                    )
                } label: {
                    SettingsLabel("Blocked Members", symbol: SettingsViewConstants.Symbol.blocked, tint: .red)
                }
                .accessibilityIdentifier(AccessibilityID.Settings.blockedMembers)
            } footer: {
                Text("You and the people you block don't see each other's activity, and neither of you can follow the other.")
                    .foregroundStyle(Palette.secondaryText)
            }
        }
    }

    /// One choice as a row with what it means under it and a check once it's the one.
    private func choice(
        _ title: LocalizedStringKey, detail: LocalizedStringKey, isOn: Bool, id: String, choose: @escaping () -> Void
    ) -> some View {
        Button {
            if !isOn { choose() }
        } label: {
            HStack(spacing: Metrics.spacingSmall) {
                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                    Text(title)
                        .foregroundStyle(Color.primary)
                    Text(detail)
                        .textRole(.meta)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: SettingsViewConstants.checked)
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.accent)
                    .opacity(isOn ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(id)
    }
}

#Preview {
    NavigationStack {
        SharingSettingsView(user: PreviewSamples.user, members: PreviewSamples.members)
    }
}
