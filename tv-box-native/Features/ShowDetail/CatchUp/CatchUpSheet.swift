import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The show so far, retold on the device as Apple Intelligence writes it, glowing until it's done.
struct CatchUpSheet: View {
    let model: CatchUpModel
    @State private var attempt = 0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
                    if model.phase == .failed {
                        ContentUnavailableView {
                            Label("Couldn't Catch You Up", systemImage: CatchUpConstants.symbol)
                        } description: {
                            failureText
                        } actions: {
                            Button("Try Again") { attempt += 1 }
                                .secondaryActionStyle()
                        }
                    } else {
                        retelling
                    }
                }
                .padding(Metrics.spacingLarge)
            }
            .navigationTitle("Catch Me Up")
            .adaptiveNavigationSubtitle(subtitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    CloseButton { dismiss() }
                }
                if model.phase == .written {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Write Again", systemImage: CatchUpConstants.againSymbol) { attempt += 1 }
                            .accessibilityIdentifier(AccessibilityID.ShowDetail.catchUpAgain)
                    }
                }
            }
        }
        .task(id: attempt) { await model.write() }
        .sensoryFeedback(.success, trigger: model.phase) { _, phase in phase == .written }
    }

    /// What went wrong, in words that say what to try.
    private var failureText: Text {
        switch model.failure {
        case .episodesDidNotLoad: Text("The episodes you've watched didn't load. Check your connection and try again.")
        case .nothingWatched: Text("Mark an episode watched and there'll be a story to catch you up on.")
        case .writerFailed, nil: Text("Apple Intelligence couldn't retell this show right now.")
        }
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
