import SwiftUI

/// Shares the year's card as an image, titled for the share sheet.
struct RecapShareLink<Label: View>: View {
    let card: Image
    let year: Int
    @ViewBuilder let label: Label

    var body: some View {
        let title = Text("My \(year, format: .number.grouping(.never)) in TV")
        ShareLink(item: card, preview: SharePreview(title, image: card)) {
            label
        }
    }
}

#Preview {
    RecapShareLink(card: Image(systemName: RecapViewConstants.Symbol.app), year: 2026) {
        Label("Share Your Year", systemImage: RecapViewConstants.Symbol.share)
    }
}
