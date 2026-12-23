import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxImport

/// The one show a photo or a name turned out to be: its poster, then which seasons have been seen, or the watchlist when none has.
struct ImportShowcase: View {
    let model: ImportModel
    let show: ReviewedShow
    let isImporting: Bool
    let onFindAnother: () -> Void
    @WideScaledMetric(relativeTo: .title) private var posterWidth = ImportViewConstants.showcasePosterWidth

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.spacingLarge) {
                FlippingPoster(picture: show.isPictured ? model.pictures.first : nil, posterPath: posterPath)
                    .frame(width: min(posterWidth, ImportViewConstants.showcaseWidestPoster))
                    .padding(.top, Metrics.spacingMedium)
                title
                if !show.seasons.isEmpty {
                    SeasonPicker(show: show) { seasons in Task { await model.setSeasons(seasons, of: show) } }
                }
            }
            .padding(.horizontal, Metrics.spacingMedium)
            .padding(.bottom, Metrics.spacingLarge)
            .frame(maxWidth: Metrics.readableWidth)
            .frame(maxWidth: .infinity)
            .background(alignment: .top) { ShowcaseBackdrop(posterPath: posterPath) }
        }
        .accessibilityIdentifier(AccessibilityID.ImportHistory.showcase)
        .safeAreaInset(edge: .bottom) { ShowcaseAction(model: model, show: show, isImporting: isImporting) }
        .task(id: show.id) { await model.prepareSeasons(of: show) }
    }

    /// The very poster in the photo, when it was one season's.
    private var posterPath: String? {
        show.seasons.first { $0.number == show.picturedSeason }?.posterPath ?? show.show.posterPath
    }

    private var title: some View {
        VStack(spacing: Metrics.spacingXSmall) {
            Text(verbatim: show.show.name)
                .font(.largeTitle.weight(.bold))
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(AccessibilityID.ImportHistory.showcaseTitle)
            facts
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
            NotThisShowMenu(model: model, show: show, onFindAnother: onFindAnother)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var facts: Text {
        let seasons = Text("^[\(show.seasons.count) season](inflect: true)")
        guard let year = show.year else { return seasons }
        return Text("\(String(year)) · \(seasons)")
    }
}

/// The poster's own colours, blurred, behind the top of the page and gone before the words start.
private struct ShowcaseBackdrop: View {
    let posterPath: String?

    var body: some View {
        RemoteImage(url: TmdbImage.poster(posterPath, size: .w342))
            .frame(height: ImportViewConstants.Showcase.backdropHeight)
            .blur(radius: ImportViewConstants.Showcase.backdropBlur, opaque: true)
            .opacity(ImportViewConstants.Showcase.backdropOpacity)
            .mask { LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom) }
            .containerRelativeFrame(.horizontal)
            // Reaches up behind the toolbar, so its colour has no edge there.
            .padding(.top, -ImportViewConstants.Showcase.backdropRise)
            .accessibilityHidden(true)
    }
}

/// Other shows it could be, and a way to find it by name.
private struct NotThisShowMenu: View {
    let model: ImportModel
    let show: ReviewedShow
    let onFindAnother: () -> Void

    var body: some View {
        Menu {
            ForEach(show.alternatives, id: \.id) { other in
                Button(other.name) { Task { await model.choose(other, for: show) } }
            }
            Button("Find Another Show…", systemImage: ImportViewConstants.Symbol.find, action: onFindAnother)
        } label: {
            Text("Not This Show?")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Palette.accent)
                .frame(minHeight: Metrics.minimumTapTarget)
                .contentShape(.rect)
        }
        .accessibilityIdentifier(AccessibilityID.ImportHistory.notThisShow)
    }
}

/// One button that says what will happen: adding the seasons picked, or saving the show for later while none is.
private struct ShowcaseAction: View {
    let model: ImportModel
    let show: ReviewedShow
    let isImporting: Bool

    var body: some View {
        AdaptiveGlassGroup {
            if show.episodes.isEmpty {
                GlassActionButton(
                    title: "Add to Watchlist", systemImage: ImportViewConstants.Symbol.watchlist, style: .prominent, isBusy: isImporting
                ) {
                    model.saveForLater([show])
                    Task { await model.save() }
                }
                .accessibilityIdentifier(AccessibilityID.ImportHistory.saveForLater)
            } else {
                ImportButton(model: model, title: "Add ^[\(show.episodes.count) Episode](inflect: true)", isImporting: isImporting)
            }
        }
        .padding(.horizontal, Metrics.spacingLarge)
        .padding(.bottom, Metrics.spacingSmall)
        .frame(maxWidth: Metrics.formMaxWidth)
    }
}

#Preview {
    NavigationStack {
        ImportShowcase(
            model: PreviewSamples.importer,
            show: ReviewedShow(
                show: ShowRef(id: 1, name: "You", posterPath: nil),
                seasons: (1 ... 5).map { ReviewedSeason(number: $0, posterPath: nil, episodeCount: 10) }, episodes: []
            ),
            isImporting: false,
            onFindAnother: {}
        )
    }
}
