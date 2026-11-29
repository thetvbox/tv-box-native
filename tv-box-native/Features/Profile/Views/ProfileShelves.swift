import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The watchlist as a row of posters like Up Next in the TV app; See All opens the full list.
struct ProfileWatchlistShelf: View {
    let model: ProfileModel
    let owner: ProfileOwner

    /// Widens with the text size, so the title under each poster wraps by words.
    @ScaledMetric(relativeTo: .footnote) private var posterWidth = ProfileViewConstants.shelfPosterWidth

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
                ScrollView(.horizontal) {
                    LazyHStack(alignment: .top, spacing: Metrics.spacingSmall) {
                        ForEach(model.watchlist.prefix(ProfileViewConstants.watchlistPreviewCount)) { item in
                            NavigationLink(value: owner.route(for: ShowRoute(item))) {
                                poster(item)
                            }
                            .buttonStyle(.pressable)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned)
                .scrollIndicators(.hidden)
                .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
            }
        }
    }

    private func poster(_ item: WatchlistItem) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            PosterImage(path: item.showPosterPath)
                .overlay(alignment: .bottomTrailing) {
                    if let provider = model.providers[item.showID] {
                        ProviderBadge(provider: provider, size: ShowsViewConstants.rowBadgeSize)
                            .padding(ShowsViewConstants.rowBadgeInset)
                    }
                }
            Text(item.showName)
                .font(.footnote.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: posterWidth)
        .accessibilityElement(children: .combine)
    }
}

/// The member's lists as covers side by side, like playlists in Music; on your own profile the first card starts a new one.
struct ProfileListsShelf: View {
    let model: ProfileModel
    let owner: ProfileOwner
    @State private var naming = false

    @ScaledMetric(relativeTo: .footnote) private var cardWidth = ProfileViewConstants.listCardWidth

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
                ScrollView(.horizontal) {
                    LazyHStack(alignment: .top, spacing: Metrics.spacingSmall) {
                        if owner.isYou {
                            newListCard
                        }
                        ForEach(model.lists, id: \.list.id) { summary in
                            let route = ListRoute(id: summary.list.id, owner: owner.member, name: summary.list.name)
                            NavigationLink(value: PeopleRoute.list(route)) {
                                card(summary)
                            }
                            .buttonStyle(.pressable)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned)
                .scrollIndicators(.hidden)
                .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
            }
        }
        .newListAlert(isPresented: $naming, model: model)
    }

    private func card(_ summary: ShowListSummary) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            // A poster-shaped frame the collage fills, so every cover on the shelf is the size of the New List card.
            Color.clear
                .aspectRatio(ShowsViewConstants.posterAspectRatio, contentMode: .fit)
                .overlay { PosterCollage(paths: summary.coverPosterPaths) }
            Text(summary.list.name)
                .font(.footnote.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            Text("^[\(summary.itemCount) show](inflect: true)")
                .font(.caption)
                .foregroundStyle(Palette.secondaryText)
        }
        .frame(width: cardWidth)
        .accessibilityElement(children: .combine)
    }

    private var dashedBorder: StrokeStyle {
        StrokeStyle(
            lineWidth: ProfileViewConstants.newListStroke,
            dash: [ProfileViewConstants.newListDashLength, ProfileViewConstants.newListDashGap]
        )
    }

    /// A dashed, empty cover with a plus, the shape of a list that isn't there yet.
    private var newListCard: some View {
        Button {
            naming = true
        } label: {
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                RoundedRectangle(cornerRadius: ShowsViewConstants.thumbnailCornerRadius, style: .continuous)
                    .strokeBorder(Palette.secondaryText, style: dashedBorder)
                    .aspectRatio(ShowsViewConstants.posterAspectRatio, contentMode: .fit)
                    .overlay {
                        Image(systemName: ProfileViewConstants.Symbol.newList)
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(Palette.accent)
                    }
                Text("New List")
                    .font(.footnote.weight(.semibold))
            }
            .frame(width: cardWidth)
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
