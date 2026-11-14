import SwiftUI
import TVBoxCore
import TVBoxDesignSystem
import TVBoxShowDetail

/// Now Watching, Watchlist, Lists, and More as equal glass buttons like Contacts, stacked as rows at accessibility sizes.
struct ShowActionsView: View {
    let model: ShowDetailModel
    let onLists: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        GlassEffectContainer(spacing: Metrics.spacingXSmall) {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Metrics.spacingXSmall) { buttons }
            } else {
                HStack(spacing: Metrics.spacingXSmall) { buttons }
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: model.isOnWatchlist)
        .sensoryFeedback(.impact(weight: .light), trigger: model.tracking.isNowWatching)
    }

    @ViewBuilder private var buttons: some View {
        let tracking = model.tracking
        if tracking.canTrackNowWatching {
            action(
                tracking.isNowWatching ? "Watching" : "Now Watching",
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
        action("Lists", symbol: ShowDetailViewConstants.Symbol.lists, isOn: false, id: AccessibilityID.ShowDetail.lists, perform: onLists)
        if tracking.canDrop {
            Menu {
                Button(
                    tracking.isDropped ? "Pick Back Up" : "Drop Show",
                    systemImage: tracking.isDropped ? ShowDetailViewConstants.Symbol.pickUp : ShowDetailViewConstants.Symbol.drop,
                    role: tracking.isDropped ? nil : .destructive
                ) {
                    Task { await model.toggleDropped() }
                }
            } label: {
                ActionLabel(title: "More", symbol: ShowDetailViewConstants.Symbol.more, stacked: !typeSize.isAccessibilitySize)
            }
            .buttonStyle(.glass)
            .accessibilityIdentifier(AccessibilityID.ShowDetail.more)
        }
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
            button.buttonStyle(.glassProminent)
        } else {
            button.buttonStyle(.glass)
        }
    }
}

/// The symbol over a one-line caption filling an equal share of the row, or an ordinary label when stacked rows are used.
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
                    .lineLimit(1)
                    .minimumScaleFactor(ShowDetailViewConstants.actionMinimumScale)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Metrics.spacingTiny)
        } else {
            Label(title, systemImage: symbol)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    @Previewable @State var model = ShowDetailModel(
        showID: OfflineConstants.Watching.severance,
        user: AppUser.sample(),
        library: AppEnvironment(mode: .uiTest(.watching)).data.members.library(for: AppUser.sample().id),
        services: AppEnvironment(mode: .uiTest(.watching)).data.showDetail
    )
    ShowActionsView(model: model) {}
        .padding()
    .task { await model.load() }
}
