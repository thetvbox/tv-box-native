import SwiftUI
import TVBoxDesignSystem
import TVBoxShowDetail

/// Start Watching, Watchlist, and Add to List as equal glass buttons like Contacts, stacked as rows at accessibility sizes.
struct ShowActionsView: View {
    let model: ShowDetailModel
    let onLists: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        AdaptiveGlassGroup(spacing: Metrics.spacingXSmall) {
            AdaptiveStack(
                regular: HStackLayout(spacing: Metrics.spacingXSmall),
                accessible: VStackLayout(alignment: .leading, spacing: Metrics.spacingXSmall)
            ) { buttons }
                .fixedSize(horizontal: false, vertical: true)
        }
        .sensoryFeedback(.impact(weight: .light), trigger: model.savedToggles)
    }

    @ViewBuilder private var buttons: some View {
        let tracking = model.tracking
        if tracking.canTrackNowWatching {
            action(
                tracking.isNowWatching ? "Watching" : "Start Watching",
                symbol: tracking.isNowWatching ? ShowDetailViewConstants.Symbol.nowWatchingOn : ShowDetailViewConstants.Symbol.nowWatching,
                isOn: tracking.isNowWatching,
                id: AccessibilityID.ShowDetail.nowWatching
            ) { Task { await model.toggleNowWatching() } }
        }
        action(
            model.isOnWatchlist ? "On Watchlist" : "Watchlist",
            symbol: model.isOnWatchlist ? ShowDetailViewConstants.Symbol.watchlistOn : ShowDetailViewConstants.Symbol.watchlist,
            isOn: model.isOnWatchlist,
            id: AccessibilityID.ShowDetail.watchlist
        ) { Task { await model.toggleWatchlist() } }
        action(
            "Add to List",
            symbol: ShowDetailViewConstants.Symbol.lists,
            isOn: false,
            id: AccessibilityID.ShowDetail.lists,
            perform: onLists
        )
    }

    /// A glass button that turns prominent while its state is on.
    @ViewBuilder
    private func action(
        _ title: LocalizedStringKey,
        symbol: String,
        isOn: Bool,
        id: String,
        perform: @escaping () -> Void
    ) -> some View {
        let button = Button(action: perform) {
            ActionLabel(title: title, symbol: symbol, stacked: !typeSize.isAccessibilitySize)
        }
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(id)
        if isOn {
            button.prominentActionStyle()
        } else {
            button.secondaryActionStyle()
        }
    }
}

/// The symbol over its caption filling an equal share of the row, or an ordinary label when stacked rows are used.
private struct ActionLabel: View {
    let title: LocalizedStringKey
    let symbol: String
    let stacked: Bool

    var body: some View {
        if stacked {
            VStack(spacing: Metrics.spacingTiny) {
                Image(systemName: symbol)
                    .font(.title3)
                    .contentTransition(.symbolEffect(.replace))
                Text(title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(ShowDetailViewConstants.actionLines)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(ShowDetailViewConstants.actionMinimumScale)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.vertical, Metrics.spacingTiny)
        } else {
            Label(title, systemImage: symbol)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    ShowActionsView(model: model) {}
        .padding()
    .task { await model.load() }
}
