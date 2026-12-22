import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The header of the rewatch log, with Log Rewatch; each logged rewatch is its own row below.
struct RewatchesHeader: View {
    let model: ShowDetailModel
    let onChooseDate: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                title
                Spacer()
                logButton
            }
            VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
                title
                logButton
            }
        }
    }

    private var title: some View {
        SectionTitle("Rewatches")
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
    }

    private var logButton: some View {
        Menu {
            WatchDateMenuItems(
                allowsUnknown: false,
                onPick: { _ in Task { await model.logRewatch(on: .now) } },
                onChooseDate: onChooseDate
            )
        } label: {
            Label("Log Rewatch", systemImage: ShowDetailViewConstants.Symbol.rewatch)
        }
        .secondaryActionStyle()
        .accessibilityIdentifier(AccessibilityID.ShowDetail.logRewatch)
    }
}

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
        RewatchesHeader(model: model) {}
        ForEach(model.rewatches) { RewatchRow(rewatch: $0) }
    }
    .task { await model.load() }
}
