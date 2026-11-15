import SwiftUI
import TVBoxShowDetail

/// Show Detail's toolbar button for a spoiler-free retelling of the show so far, with Apple Intelligence's symbol.
struct CatchUpButton: View {
    let model: ShowDetailModel
    @State private var catchUp: CatchUpModel?

    var body: some View {
        Button("Catch Me Up", systemImage: CatchUpConstants.symbol) {
            catchUp = model.makeCatchUp()
        }
        .accessibilityHint(Text("Retells the show up to your last episode, without spoilers."))
        .accessibilityIdentifier(AccessibilityID.ShowDetail.catchUp)
        .sheet(item: $catchUp) { CatchUpSheet(model: $0) }
    }
}

#Preview {
    NavigationStack {
        Text(verbatim: "Severance")
            .toolbar { CatchUpButton(model: PreviewSamples.showDetail()) }
    }
}
