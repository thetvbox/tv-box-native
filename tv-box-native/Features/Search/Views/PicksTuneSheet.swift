import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// Tune Picks: the picks stay in view at the top and rearrange as genres, how new, and services change below.
struct PicksTuneSheet: View {
    let picks: PicksModel
    @State private var showsEveryGenre = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var height

    var body: some View {
        NavigationStack {
            Form {
                if !keepsPreviewInView {
                    PicksPreview(picks: picks)
                        .listRowInsets(EdgeInsets())
                }
                genres
                age
                services
                influences
            }
            .adaptiveTopBar { if keepsPreviewInView { PicksPreview(picks: picks) } }
            .navigationTitle("Tune Picks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !picks.tuning.isUntouched {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Reset") { Task { await picks.reset() } }
                            .accessibilityIdentifier(AccessibilityID.Search.resetPicks)
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    ConfirmButton(Text("Done")) { dismiss() }
                }
            }
            .sensoryFeedback(.selection, trigger: picks.tuning)
            .motionSensitiveAnimation(.snappy, value: picks.tuning)
            .motionSensitiveAnimation(.snappy, value: showsEveryGenre)
        }
    }

    /// Large text and a phone on its side leave too little room under a fixed row of posters, so there it scrolls away.
    private var keepsPreviewInView: Bool {
        !typeSize.isAccessibilitySize && height != .compact
    }

    /// The genres the member watches most, then every other one on request.
    private var genres: some View {
        Section {
            ForEach(showsEveryGenre ? picks.genres : picks.mainGenres, id: \.id) { genre in
                PickGenreRow(genre: genre, picks: picks)
            }
            if !showsEveryGenre {
                Button { showsEveryGenre = true } label: {
                    HStack {
                        Text("All Genres")
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: SearchViewConstants.Symbol.expand)
                            .font(.footnote.weight(.semibold))
                            .accessibilityHidden(true)
                    }
                }
                .accessibilityIdentifier(AccessibilityID.Search.allGenres)
            }
        } header: {
            Text("Genres")
        } footer: {
            Text("Each bar shows how much a genre counts toward your picks.")
        }
    }

    private var age: some View {
        Section {
            Picker("How New", selection: Binding { picks.tuning.age } set: { age in Task { await picks.setAge(age) } }) {
                Text("New").tag(PicksTuning.Age.new)
                Text("Popular Now").tag(PicksTuning.Age.current)
                Text("Any Age").tag(PicksTuning.Age.any)
            }
            .pickerStyle(.segmented)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .accessibilityIdentifier(AccessibilityID.Search.picksAge)
        } header: {
            Text("How New")
        } footer: {
            switch picks.tuning.age {
            case .new: Text("Shows that began in the last year.")
            case .current: Text("Shows in a Top 10, trending, or from the last couple of years.")
            case .any: Text("Older shows too.")
            }
        }
    }

    @ViewBuilder private var services: some View {
        if !picks.streamingServices.isEmpty {
            Section {
                PickServiceGrid(picks: picks)
            } header: {
                Text("Your Services")
            } footer: {
                if chosenServices.isEmpty {
                    Text("Choose yours to see only what you can watch.")
                } else {
                    Text("Only shows on \(chosenServices.formatted(.list(type: .or))).")
                }
            }
        }
    }

    private var chosenServices: [String] {
        picks.streamingServices.map(\.providerName).filter(picks.tuning.services.contains).map(ServiceName.short)
    }

    private var influences: some View {
        let counted = picks.influences.filter(picks.counts)
        return Section {
            NavigationLink {
                PickInfluences(picks: picks)
            } label: {
                AdaptiveStack {
                    Text("Based On")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    PosterFan(shows: Array(counted.prefix(SearchViewConstants.fannedPosters)))
                    Text("^[\(counted.count) Show](inflect: true)")
                        .foregroundStyle(Palette.secondaryText)
                }
            }
            .accessibilityIdentifier(AccessibilityID.Search.picksBasedOn)
        } footer: {
            Text("In Search, touch and hold a pick to ask for more or less like it.")
        }
    }
}

/// A few posters overlapping, the strongest influence in front.
private struct PosterFan: View {
    let shows: [ShowRef]

    var body: some View {
        HStack(spacing: -SearchViewConstants.fannedOverlap) {
            ForEach(Array(shows.enumerated()), id: \.element.id) { index, show in
                PosterImage(path: show.posterPath, size: .w154, compact: true)
                    .frame(width: SearchViewConstants.fannedPosterWidth)
                    .overlay {
                        RoundedRectangle(cornerRadius: ShowsViewConstants.thumbnailCornerRadius, style: .continuous)
                            .stroke(Palette.card, lineWidth: SearchViewConstants.fannedBorder)
                    }
                    .zIndex(-Double(index))
            }
        }
    }
}

#Preview {
    @Previewable @State var search = PreviewSamples.searchModel
    @Previewable @State var picks = PreviewSamples.picks
    PicksTuneSheet(picks: picks)
        .task { await PreviewSamples.fill(picks, from: search) }
}
