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
                LinkRowLabel(
                    symbol: CatchUpConstants.symbol, title: Text("Catch Me Up").font(.subheadline.weight(.semibold)), detail: detail
                )
            }
            .buttonStyle(.pressable)
            .accessibilityHint(Text("Retells the show up to your last episode, without spoilers."))
            .accessibilityIdentifier(AccessibilityID.ShowDetail.catchUp)
        }
        .sheet(item: $catchUp) { CatchUpSheet(model: $0) }
    }

    private var detail: Text {
        let story = model.lastWatched.map { Text("The story up to S\($0.season), E\($0.episode)") } ?? Text("The story so far")
        return story.font(.footnote)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    CatchUpRow(model: model)
        .padding()
        .task { await model.load() }
}
