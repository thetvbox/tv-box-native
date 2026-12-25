import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// One finished rewatch and the day it ended.
struct RewatchRow: View {
    let rewatch: ShowRewatch

    var body: some View {
        Label {
            Text(rewatch.rewatchedAt, format: .dateTime.day().month(.wide).year())
        } icon: {
            Image(systemName: ShowDetailViewConstants.Symbol.rewatch)
                .foregroundStyle(Palette.accent)
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    List {
        ForEach(model.rewatches) { RewatchRow(rewatch: $0) }
    }
    .task { await model.load() }
}
