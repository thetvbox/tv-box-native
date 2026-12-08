import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The first shows saved for later in the same poster grid as Home's; the title opens the whole watchlist.
struct ProfileWatchlistShelf: View {
    let model: ProfileModel
    let owner: ProfileOwner
    @TileMinimumWidth(ShowsViewConstants.gridMinimumWidth) private var minimumWidth

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader(
                "Watchlist",
                seeAll: .library(owner.member, .watchlist, .recent),
                seeAllIdentifier: AccessibilityID.Profile.library(ProfileSection.watchlist.name)
            )
            if model.watchlist.isEmpty {
                CardPlaceholder(
                    title: "Nothing Saved for Later",
                    message: owner.isYou
                        ? Text("Add a show to your watchlist from its page.")
                        : Text("@\(owner.member.username) hasn't saved any shows.")
                )
                .profileCard()
                .padding(.horizontal, Metrics.spacingMedium)
            } else {
                TileGrid(minimumWidth: minimumWidth, spacing: Metrics.spacingSmall) {
                    ForEach(model.watchlist.prefix(ProfileViewConstants.watchlistPreviewCount)) { item in
                        NavigationLink(value: owner.route(for: ShowRoute(item))) {
                            HomePoster(path: item.showPosterPath, name: item.showName)
                        }
                        .buttonStyle(.pressable)
                    }
                }
                .padding(.horizontal, Metrics.spacingMedium)
            }
        }
    }
}

/// The member's lists two across, drawn as Home draws them; on your own profile a dashed tile first starts a new one.
struct ProfileListsShelf: View {
    let model: ProfileModel
    let owner: ProfileOwner
    @State private var naming = false
    @TileMinimumWidth(HomeViewConstants.tileMinimumWidth) private var minimumWidth

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader(
                "Lists",
                seeAll: .library(owner.member, .lists, .recent),
                seeAllIdentifier: AccessibilityID.Profile.library(ProfileSection.lists.name)
            )
            if model.lists.isEmpty, !owner.isYou {
                CardPlaceholder(title: "No Lists Yet", message: Text("@\(owner.member.username) hasn't made any lists."))
                    .profileCard()
                    .padding(.horizontal, Metrics.spacingMedium)
            } else {
                TileGrid(minimumWidth: minimumWidth, spacing: Metrics.spacingMedium) {
                    if owner.isYou {
                        newListTile
                    }
                    ForEach(model.lists.prefix(shownLists), id: \.list.id) { summary in
                        let route = ListRoute(id: summary.list.id, owner: owner.member, name: summary.list.name)
                        NavigationLink(value: PeopleRoute.list(route)) {
                            ListCoverTile(summary: summary)
                        }
                        .buttonStyle(.pressable)
                    }
                }
                .padding(.horizontal, Metrics.spacingMedium)
            }
        }
        .newListAlert(isPresented: $naming, model: model)
    }

    /// The New List tile takes one of the places, so your own profile shows one list fewer.
    private var shownLists: Int {
        owner.isYou ? HomeViewConstants.listsPreviewCount - 1 : HomeViewConstants.listsPreviewCount
    }

    private var dashedBorder: StrokeStyle {
        StrokeStyle(
            lineWidth: ProfileViewConstants.newListStroke,
            dash: [ProfileViewConstants.newListDashLength, ProfileViewConstants.newListDashGap]
        )
    }

    /// A dashed, empty cover with a plus, the shape of a list that isn't there yet.
    private var newListTile: some View {
        Button {
            naming = true
        } label: {
            VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
                RoundedRectangle(cornerRadius: ShowsViewConstants.thumbnailCornerRadius, style: .continuous)
                    .strokeBorder(Palette.secondaryText, style: dashedBorder)
                    .aspectRatio(ShowsViewConstants.posterAspectRatio, contentMode: .fit)
                    .overlay {
                        Image(systemName: ProfileViewConstants.Symbol.newList)
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(Palette.accent)
                    }
                Text("New List")
                    .font(.subheadline.weight(.semibold))
            }
            .frame(maxHeight: .infinity, alignment: .top)
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(Text("New List"))
        .accessibilityIdentifier(AccessibilityID.Profile.newListCard)
    }
}

/// Shows that were stopped partway, as one Settings-style row at the foot of the profile.
struct ProfileDroppedRow: View {
    let model: ProfileModel
    let owner: ProfileOwner

    var body: some View {
        NavigationLink(value: PeopleRoute.library(owner.member, .dropped, .recent)) {
            HStack(spacing: Metrics.spacingSmall) {
                Image(systemName: ProfileSection.dropped.symbol)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: ProfileViewConstants.librarySymbolSize, height: ProfileViewConstants.librarySymbolSize)
                    .background(
                        ProfileSection.dropped.tint.gradient,
                        in: .rect(cornerRadius: ProfileViewConstants.librarySymbolCorner, style: .continuous)
                    )
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                    Text(ProfileSection.dropped.title)
                        .font(.body)
                        .foregroundStyle(Color.primary)
                    Text("Shows stopped partway")
                        .textRole(.meta)
                        .foregroundStyle(Palette.secondaryText)
                }
                Spacer(minLength: Metrics.spacingXSmall)
                Text(model.dropped.count, format: .number)
                    .foregroundStyle(Palette.secondaryText)
                    .contentTransition(.numericText(value: Double(model.dropped.count)))
                Image(systemName: ProfileViewConstants.Symbol.disclosure)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Metrics.spacingMedium)
            .frame(minHeight: ProfileViewConstants.libraryRowHeight)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .profileCard()
        .padding(.horizontal, Metrics.spacingMedium)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(AccessibilityID.Profile.library(ProfileSection.dropped.name))
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    NavigationStack {
        ScrollView {
            VStack(spacing: Metrics.spacingLarge) {
                ProfileWatchlistShelf(model: model, owner: PreviewSamples.owner)
                ProfileListsShelf(model: model, owner: PreviewSamples.owner)
                ProfileDroppedRow(model: model, owner: PreviewSamples.owner)
            }
        }
        .background(Palette.groupedBackground)
    }
    .task { await model.load() }
}
