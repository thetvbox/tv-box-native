import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxImport

/// The end of an import: the posters that came in landing together, what was added, and a way to add more.
struct ImportFinishedView: View {
    let outcome: ImportOutcome
    let onAddMore: () -> Void
    let onDone: () -> Void
    @State private var hasLanded = false

    var body: some View {
        ContentUnavailableView {
            VStack(spacing: Metrics.spacingMedium) {
                // Always in place, so the words and buttons below never move as it lands.
                PosterFan(shows: outcome.shows + outcome.saved, width: ImportViewConstants.finishedPosterWidth)
                    .scaleEffect(hasLanded ? 1 : ImportViewConstants.landingScale)
                    .opacity(hasLanded ? 1 : 0)
                Label("All Set", systemImage: ImportViewConstants.Symbol.finished)
                    .symbolRenderingMode(.multicolor)
                    .symbolEffect(.bounce, value: hasLanded)
            }
        } description: {
            VStack(spacing: Metrics.spacingXSmall) {
                if !outcome.shows.isEmpty { added }
                if !outcome.saved.isEmpty { saved }
            }
            .foregroundStyle(Palette.secondaryText)
        } actions: {
            Button("Done", action: onDone)
                .prominentActionStyle()
                .controlSize(.large)
                .accessibilityIdentifier(AccessibilityID.ImportHistory.done)
            Button("Add More", action: onAddMore)
                .font(.body.weight(.medium))
                .frame(minHeight: Metrics.minimumTapTarget)
                .accessibilityIdentifier(AccessibilityID.ImportHistory.addMore)
        }
        .motionSensitiveAnimation(.bouncy, value: hasLanded)
        .onAppear { hasLanded = true }
    }

    /// One show by its name, or several by how many.
    private var added: Text {
        guard outcome.added > 0 else { return Text("You'd already logged all of these.") }
        let episodes = Text("Added ^[\(outcome.added) new episode](inflect: true)")
        if outcome.shows.count == 1, let show = outcome.shows.first {
            return Text("\(episodes) of \(show.name). Your profile counts them now.")
        }
        return Text("\(episodes) from ^[\(outcome.shows.count) show](inflect: true). Your profile counts them now.")
    }

    private var saved: Text {
        if outcome.saved.count == 1, let show = outcome.saved.first { return Text("\(show.name) is on your watchlist.") }
        return Text("^[\(outcome.saved.count) show](inflect: true) are on your watchlist.")
    }
}

#Preview {
    ImportFinishedView(
        outcome: ImportOutcome(added: 50, shows: [ShowRef(id: 1, name: "You", posterPath: nil)]), onAddMore: {}, onDone: {}
    )
}
