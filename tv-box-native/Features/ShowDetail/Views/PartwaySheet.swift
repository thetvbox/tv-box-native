import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// Offers to skip ahead, at the foot of the card of a show that's just been started.
struct PartwayRow: View {
    let model: ShowDetailModel
    @State private var isAsking = false

    var body: some View {
        VStack(spacing: Metrics.spacingXSmall) {
            Divider()
            Button { isAsking = true } label: {
                LinkRowLabel(
                    symbol: ShowDetailViewConstants.Symbol.partway,
                    title: Text("Already Partway Through?").font(.subheadline.weight(.semibold)),
                    detail: Text("Skip to the episode you're on").font(.footnote)
                )
            }
            .buttonStyle(.pressable)
            .accessibilityIdentifier(AccessibilityID.Partway.open)
        }
        .sheet(isPresented: $isAsking) { PartwaySheet(model: model) }
    }
}

/// Wheels for the season, when there's more than one, and the episode someone is on, and what choosing them marks.
struct PartwaySheet: View {
    @State private var model: ShowDetailModel
    @State private var season: Int?
    @State private var episode = 1
    @State private var isSaving = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    init(model: ShowDetailModel) {
        _model = State(initialValue: model)
    }

    private var next: EpisodeKey? {
        season.map { EpisodeKey(season: $0, episode: episode) }
    }

    /// How many episodes choosing this one marks.
    private var marks: Int {
        next.map(model.unwatchedCount(before:)) ?? 0
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                PhasedContent(phase: model.phase, failure: ShowLoadFailure(model: model)) { question }
                    .padding(.horizontal, Metrics.spacingLarge)
                    .padding(.bottom, Metrics.spacingLarge)
                    .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .navigationTitle("Which Episode Are You On?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    CloseButton { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    ConfirmButton {
                        guard let next else { return }
                        save { await model.markWatched(before: next) }
                    }
                    .disabled(marks == 0 || isSaving)
                    .accessibilityIdentifier(AccessibilityID.Partway.save)
                }
            }
        }
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .task { await model.loadOnce() }
        .task(id: model.phase == .loaded) {
            if model.phase == .loaded, season == nil { season = model.seasonsOut.first }
        }
        .task(id: season) {
            guard let season else { return }
            await model.readEpisodes(ofSeason: season)
        }
        .onChange(of: season) { episode = 1 }
        .errorAlert(message: model.errorMessage, dismiss: model.dismissError)
    }

    private var question: some View {
        VStack(spacing: Metrics.spacingMedium) {
            HStack(spacing: 0) {
                if model.seasonsOut.count > 1 { seasonWheel }
                episodeWheel
            }
            outcome
                .font(.headline)
                .contentTransition(.numericText())
                .motionSensitiveAnimation(.snappy, value: marks)
            Button { save { await model.markAllCaughtUp() } } label: {
                Text("I've Seen Everything So Far")
                    .fontWeight(.semibold)
                    .frame(minHeight: Metrics.minimumTapTarget)
                    .contentShape(.rect)
            }
            .buttonStyle(.borderless)
            .disabled(isSaving)
            .accessibilityIdentifier(AccessibilityID.Partway.everything)
        }
        .multilineTextAlignment(.center)
    }

    private var seasonWheel: some View {
        Picker("Season", selection: $season) {
            ForEach(model.seasonsOut, id: \.self) { number in
                Text("Season \(number)").tag(Int?.some(number))
            }
        }
        .pickerStyle(.wheel)
        .accessibilityIdentifier(AccessibilityID.Partway.season)
    }

    @ViewBuilder private var episodeWheel: some View {
        if let season, let episodes = model.episodesOut(inSeason: season) {
            Picker("Episode", selection: $episode) {
                ForEach(episodes) { episode in
                    Text("Episode \(episode.episodeNumber)").tag(episode.episodeNumber)
                }
            }
            .pickerStyle(.wheel)
            .id(season)
            .accessibilityIdentifier(AccessibilityID.Partway.episode)
        } else if let season, let error = model.readingError(ofSeason: season) {
            VStack(spacing: Metrics.spacingSmall) {
                ErrorText(message: error)
                Button("Try Again") { Task { await model.readEpisodes(ofSeason: season) } }
                    .secondaryActionStyle()
                    .accessibilityIdentifier(AccessibilityID.Partway.retry)
            }
            .frame(maxWidth: .infinity)
        } else {
            LoadingIndicator()
                .frame(maxWidth: .infinity)
        }
    }

    private var outcome: Text {
        marks == 0
            ? Text("Pick the episode you'll watch next.")
            : Text("Marks ^[\(marks) episode](inflect: true) as watched")
    }

    /// Closes once everything is saved; the page behind offers the undo.
    private func save(_ saving: @escaping () async -> Bool) {
        guard !isSaving else { return }
        isSaving = true
        Task {
            if await saving() { dismiss() }
            isSaving = false
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    Color.clear
        .sheet(isPresented: .constant(true)) { PartwaySheet(model: model) }
}
