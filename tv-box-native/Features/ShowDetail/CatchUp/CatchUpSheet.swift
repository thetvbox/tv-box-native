import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The show so far, retold on the device as Apple Intelligence writes it, glowing until it's done.
struct CatchUpSheet: View {
    let model: CatchUpModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
                    if model.phase == .failed {
                        ContentUnavailableView {
                            Label("Couldn't Catch You Up", systemImage: CatchUpConstants.symbol)
                        } description: {
                            Text("Apple Intelligence couldn't retell this show right now.")
                        } actions: {
                            Button("Try Again") { Task { await model.write() } }
                                .buttonStyle(.glass)
                        }
                    } else {
                        retelling
                    }
                }
                .padding(Metrics.spacingLarge)
            }
            .navigationTitle("Catch Me Up")
            .navigationSubtitle(subtitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                if model.phase == .written {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Write Again", systemImage: CatchUpConstants.againSymbol) { Task { await model.write() } }
                            .accessibilityIdentifier(AccessibilityID.ShowDetail.catchUpAgain)
                    }
                }
            }
        }
        .task { await model.write() }
        .sensoryFeedback(.success, trigger: model.phase) { _, phase in phase == .written }
    }

    private var retelling: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
            Text(model.text.isEmpty ? String(localized: "Reading what you've watched…") : model.text)
                .font(.body)
                .foregroundStyle(model.text.isEmpty ? Palette.secondaryText : .primary)
                .contentTransition(.opacity)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Metrics.spacingMedium)
                .background(.fill.quinary, in: .rect(cornerRadius: CatchUpConstants.cornerRadius, style: .continuous))
                .intelligenceGlow(model.phase != .written)
                .motionSensitiveAnimation(value: model.text)
                .accessibilityIdentifier(AccessibilityID.ShowDetail.catchUpText)
            Label(
                "Written on this iPhone by Apple Intelligence from episode summaries, with nothing past where you are.",
                systemImage: CatchUpConstants.symbol
            )
                .font(.footnote)
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private var subtitle: Text {
        guard let last = model.lastEpisode else { return Text(model.showName) }
        return Text("\(model.showName) · Up to S\(last.season) E\(last.episode)")
    }
}

#Preview {
    Color.clear.sheet(isPresented: .constant(true)) {
        CatchUpSheet(model: PreviewSamples.catchUp)
    }
}
