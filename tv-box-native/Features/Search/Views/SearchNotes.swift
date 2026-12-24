import SwiftUI
import TVBoxDesignSystem
import TVBoxSearch

/// What's worth knowing about how a plain-words search was read: movies left out, words that meant nothing, and Apple Intelligence's help.
struct SearchNotes: View {
    let understood: UnderstoodSearch

    var body: some View {
        if understood.asksForFilms || !understood.unplaced.isEmpty || understood.usedIntelligence || isClose {
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                if understood.isNearest {
                    Text("Nothing fits all of that, so these come closest.")
                } else if !understood.letGo.isEmpty {
                    Text("Nothing fits all of that, so these come closest without “\(names(understood.letGo))”.")
                }
                if understood.asksForFilms {
                    Text("TV Box is all TV, so these are shows rather than movies.")
                }
                if !understood.unplaced.isEmpty, !understood.isNearest {
                    Text("Left out “\(understood.unplaced.formatted(.list(type: .and)))”, which didn't match anything.")
                }
                if understood.usedIntelligence {
                    Label("Read with Apple Intelligence", systemImage: SearchViewConstants.Symbol.intelligence)
                }
            }
            .textRole(.meta)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var isClose: Bool { understood.isNearest || !understood.letGo.isEmpty }

    private func names(_ terms: [SearchTerm]) -> String {
        terms.map(\.title).formatted(.list(type: .and))
    }
}

/// Says a longer request is being worked out, with the symbol breathing while it is.
struct SearchThinking: View {
    var body: some View {
        Label {
            Text("Working out what you mean…")
        } icon: {
            Image(systemName: SearchViewConstants.Symbol.intelligence)
                .symbolEffect(.breathe)
        }
        .font(.subheadline.weight(.medium))
        .foregroundStyle(Palette.secondaryText)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, Metrics.spacingSmall)
        .accessibilityIdentifier(AccessibilityID.Search.thinking)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.searchModel
    VStack(alignment: .leading) {
        SearchThinking()
        if let understood = model.understood { SearchNotes(understood: understood) }
    }
    .padding()
    .task { await model.search("drama movies") }
}
