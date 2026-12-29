import AuthenticationServices
import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem

/// Your passkeys, with where each is kept and when it last signed you in, or what one is for when there's none yet.
struct PasskeySettingsView: View {
    let model: PasskeysModel
    @State private var leaving: Passkey?
    @Environment(\.authorizationController) private var authorizationController

    var body: some View {
        Group {
            if model.isLoaded {
                form
            } else if let error = model.loadError {
                LoadFailureView(title: "Couldn't Load Your Passkeys", message: error, retryID: AccessibilityID.Passkeys.retry) {
                    await model.load()
                }
            } else {
                LoadingIndicator()
            }
        }
        .navigationTitle("Passkeys")
        .readableContentWidth()
        .navigationBarTitleDisplayMode(.inline)
        .errorAlert("Something Went Wrong", message: model.errorMessage, dismiss: model.dismissError)
        .confirmationDialog("Remove This Passkey?", isPresented: isLeaving, titleVisibility: .visible, presenting: leaving) { passkey in
            Button("Remove Passkey", role: .destructive) { Task { await model.remove(passkey) } }
                .accessibilityIdentifier(AccessibilityID.Passkeys.confirmRemove)
        } message: { _ in
            Text("It stops signing you in. You can still use your other ways in below, and add a passkey again at any time.")
        }
        .sensoryFeedback(.success, trigger: model.addedCount)
        .task { await model.load() }
    }

    private var form: some View {
        Form {
            if model.passkeys.isEmpty { invitation } else { saved }
            if !model.logins.isEmpty { otherWays }
        }
        .motionSensitiveAnimation(.snappy, value: model.passkeys)
    }

    /// What a passkey does, for someone without one.
    private var invitation: some View {
        Section {
            VStack(spacing: Metrics.spacingSmall) {
                Image(systemName: SettingsViewConstants.Symbol.passkey)
                    .font(.system(size: SettingsViewConstants.passkeySymbolSize))
                    .foregroundStyle(Palette.accent)
                    .accessibilityHidden(true)
                Text("Sign In With Just a Glance")
                    .font(.title2.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                Text("A passkey signs you in with Face ID or Touch ID, so there's no code to wait for and no password to remember.")
                    .textRole(.rowDetail)
                GlassActionButton(title: "Add a Passkey", style: .prominent, isBusy: model.isAdding, action: add)
                    .accessibilityIdentifier(AccessibilityID.Passkeys.add)
                    .padding(.top, Metrics.spacingXSmall)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Metrics.spacingSmall)
        }
    }

    private var saved: some View {
        Section {
            ForEach(model.passkeys) { passkey in
                PasskeyRow(passkey: passkey, isRemoving: model.removing == passkey.id) { leaving = passkey }
            }
            Button(action: add) {
                BusyLabel(isBusy: model.isAdding) { Text("Add Another Passkey") }
            }
            .disabled(model.isAdding)
            .accessibilityIdentifier(AccessibilityID.Passkeys.add)
        } header: {
            SectionTitle("Your Passkeys")
        } footer: {
            Text("""
                You're set up to sign in with Face ID or Touch ID. One passkey is usually enough, since Apple Passwords carries it to \
                your other devices. Add another only to keep one in a different password app.
                """)
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private var otherWays: some View {
        Section {
            ForEach(model.logins, id: \.self) { login in
                LabeledContent {
                    (login.hidesEmail ? Text("Email Hidden") : Text(verbatim: login.email ?? ""))
                        .foregroundStyle(Palette.secondaryText)
                } label: {
                    switch login.provider {
                    case .apple: SettingsLabel("Apple", symbol: SettingsViewConstants.Symbol.apple, tint: .black)
                    case .email: SettingsLabel("Email Code", symbol: SettingsViewConstants.Symbol.contact, tint: .blue)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        } header: {
            SectionTitle("Other Ways You Sign In")
        }
    }

    private var isLeaving: Binding<Bool> {
        Binding(get: { leaving != nil }, set: { shown in if !shown { leaving = nil } })
    }

    private func add() {
        Task { await model.add(authorize: PasskeyAuthorizer.registration(using: authorizationController)) }
    }
}

/// One passkey: the app that keeps it, when it was made, when it was last used, and a way to remove it.
private struct PasskeyRow: View {
    let passkey: Passkey
    let isRemoving: Bool
    let onRemove: () -> Void

    var body: some View {
        AdaptiveStack {
            IconTile(symbol: SettingsViewConstants.Symbol.passkey, tint: .green)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                name
                    .textRole(.rowTitle)
                Text("Added \(passkey.createdAt, format: .dateTime.month(.abbreviated).day().year())")
                    .textRole(.rowDetail)
                if let used = passkey.lastUsedAt {
                    Text("Last used \(used, format: .dateTime.month(.abbreviated).day().year())")
                        .textRole(.rowDetail)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            if isRemoving {
                ProgressView()
            } else {
                Button(role: .destructive, action: onRemove) {
                    Image(systemName: SettingsViewConstants.Symbol.remove)
                        .foregroundStyle(Palette.error)
                        .frame(minWidth: Metrics.minimumTapTarget, minHeight: Metrics.minimumTapTarget)
                        .contentShape(.rect)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(Text("Remove Passkey"))
                .accessibilityIdentifier(AccessibilityID.Passkeys.remove)
            }
        }
    }

    private var name: Text {
        passkey.keeper.map { Text(verbatim: $0) } ?? Text("Passkey")
    }
}

#Preview {
    NavigationStack {
        PasskeySettingsView(model: PreviewSamples.environment(.watching).authModel.makePasskeysModel { _ in })
    }
}
