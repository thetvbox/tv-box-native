import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// Shows to begin with, for someone who has none yet: what's popular now, each with its own Start, then the ways to add others.
struct FirstShows: View {
    let model: TrendingModel
    let library: UserLibrary
    let zoom: Namespace.ID
    let onStart: (ShowRef) async -> Void
    let onFind: () -> Void
    let onImport: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingLarge) {
            PhasedContent(phase: model.phase, failure: failure) { shows } placeholder: {
                VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
                    heading
                    SearchLoadingGrid()
                }
            }
            others
        }
        .pageMargins()
        .task { await model.load() }
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            SectionHeader(Text("What Are You Watching?"))
            Text("Start a show and TV Box keeps your place in it.")
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private var shows: some View {
        let offered = Array(model.firstShows.prefix(HomeViewConstants.firstShowCount))
        return VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
            heading
            PosterGrid(rowSpacing: Metrics.spacingLarge) {
                ForEach(Array(offered.enumerated()), id: \.element.id) { index, show in
                    FirstShowCard(show: show, provider: model.badges[show.id], library: library, zoom: zoom, onStart: onStart)
                        .shelfEntrance(at: index)
                }
            }
            .motionSensitiveAnimation(Motion.entrance, value: offered.map(\.id))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.Home.firstShows)
        }
    }

    /// For a show that isn't among them, or a history kept somewhere else.
    private var others: some View {
        AdaptiveGlassGroup {
            FittingRow {
                Button(action: onFind) {
                    Label("Find a Show", systemImage: HomeViewConstants.Symbol.findShow)
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier(AccessibilityID.Home.findShow)
                Button(action: onImport) {
                    Label("Import History", systemImage: HomeViewConstants.Symbol.importHistory)
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier(AccessibilityID.Home.importHistory)
            }
            .secondaryActionStyle()
            .controlSize(.large)
        }
        .readableContentWidth(Metrics.formMaxWidth)
    }

    private var failure: some View {
        LoadFailureView(title: "Couldn't Load Shows", message: model.errorMessage, retryID: AccessibilityID.Home.retryFirstShows) {
            await model.load()
        }
    }
}

/// A poster that opens the show, over a button that starts it straight away.
private struct FirstShowCard: View {
    let show: TmdbShowSummary
    let provider: ResolvedProvider?
    let library: UserLibrary
    let zoom: Namespace.ID
    let onStart: (ShowRef) async -> Void
    @State private var isStarting = false

    var body: some View {
        let source = HomeViewConstants.firstShowZoom(show.id)
        VStack(spacing: Metrics.spacingXSmall) {
            NavigationLink(value: PeopleRoute.show(ShowRoute(show).zooming(from: source))) {
                ShowPosterCard(show: show, provider: provider, onShelf: true)
                    .matchedTransitionSource(id: source, in: zoom)
            }
            .buttonStyle(.pressable)
            .contextMenu { ShowPosterMenu(show: show, library: library) }
            Button {
                guard !isStarting else { return }
                Task {
                    isStarting = true
                    await onStart(show.ref)
                    isStarting = false
                }
            } label: {
                Text("Start")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .secondaryActionStyle()
            .accessibilityLabel(Text("Start Watching \(show.name)"))
            .accessibilityIdentifier(AccessibilityID.Home.startShow(show.id))
        }
    }
}

#Preview {
    @Previewable @Namespace var zoom
    NavigationStack {
        ScrollView {
            FirstShows(
                model: PreviewSamples.members.trending(for: PreviewSamples.user.id), library: PreviewSamples.library, zoom: zoom,
                onStart: { _ in }, onFind: {}, onImport: {}
            )
        }
    }
}
