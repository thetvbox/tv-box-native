import SwiftUI
import TVBoxData
import TVBoxDesignSystem

extension View {
    /// Floats the latest undoable change above the bottom edge in a glass capsule until it expires or is undone.
    func undoToast(_ undo: UndoSlot) -> some View {
        modifier(UndoToast(undo: undo))
    }
}

private struct UndoToast: ViewModifier {
    let undo: UndoSlot
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverOn

    func body(content: Content) -> some View {
        content
            .safeAreaInset(edge: .bottom) {
                if let action = undo.current {
                    toast(action)
                        .id(action.id)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .motionSensitiveAnimation(.snappy, value: undo.current?.id)
            .onChange(of: voiceOverOn, initial: true) { _, on in undo.allowsMoreTime = on }
            .onChange(of: undo.current?.id) {
                guard let message = undo.current?.message else { return }
                AccessibilityNotification.Announcement(message).post()
            }
    }

    private func toast(_ action: UndoAction) -> some View {
        HStack(spacing: Metrics.spacingSmall) {
            Text(action.message)
                .font(.subheadline)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                Task { await undo.perform() }
            } label: {
                Label("Undo", systemImage: ShowsViewConstants.undoSymbol)
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.glassProminent)
            .accessibilityIdentifier(AccessibilityID.Undo.button)
        }
        .padding(.leading, Metrics.spacingMedium)
        .padding(.trailing, Metrics.spacingTiny)
        .padding(.vertical, Metrics.spacingTiny)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, Metrics.spacingMedium)
        .padding(.bottom, Metrics.spacingXSmall)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.Undo.toast)
    }
}
