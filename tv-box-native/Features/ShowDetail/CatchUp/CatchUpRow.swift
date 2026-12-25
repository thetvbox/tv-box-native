import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// Catch Me Up at the foot of the Up Next card: a spoiler-free retelling, there for the moment before pressing play again.
struct CatchUpRow: View {
    let model: ShowDetailModel
    @State private var catchUp: CatchUpModel?

    var body: some View {
        VStack(spacing: Metrics.spacingXSmall) {
            Divider()
            Button { catchUp = model.makeCatchUp() } label: {
                HStack(spacing: Metrics.spacingSmall) {
                    Image(systemName: CatchUpConstants.symbol)
                        .font(.title3)
                        .foregroundStyle(Palette.accent)
                        .accessibilityHidden(true)
                    // One text for both lines, so VoiceOver reads exactly what shows.
                    Text("\(title)\n\(detail)")
                        .lineSpacing(Metrics.spacingTiny)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: ShowDetailViewConstants.Symbol.disclosure)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Palette.secondaryText)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: Metrics.minimumTapTarget)
                .contentShape(.rect)
            }
            .buttonStyle(.pressable)
            .accessibilityHint(Text("Retells the show up to your last episode, without spoilers."))
            .accessibilityIdentifier(AccessibilityID.ShowDetail.catchUp)
        }
        .sheet(item: $catchUp) { CatchUpSheet(model: $0) }
    }

    private var title: Text {
        Text("Catch Me Up").font(.subheadline.weight(.semibold)).foregroundStyle(Color.primary)
    }

    private var detail: Text {
        let story = model.lastWatched.map { Text("The story up to S\($0.season), E\($0.episode)") } ?? Text("The story so far")
        return story.font(.footnote).foregroundStyle(Palette.secondaryText)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    CatchUpRow(model: model)
        .padding()
        .task { await model.load() }
}
