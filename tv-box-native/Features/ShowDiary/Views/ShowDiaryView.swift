import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// One member's history with one show: the poster and their rating up top, then their rewatches and every episode, newest first.
struct ShowDiaryView: View {
    let member: MemberRoute
    let show: ShowRoute
    /// Whoever is looking, so names past where they are stay hidden when Hide Spoilers is on.
    let viewerID: UUID
    let data: DataServices
    @State private var model: ShowDiaryModel?
    @State private var revealed: Set<EpisodeKey> = []
    @Environment(\.hidesSpoilers) private var hidesSpoilers

    var body: some View {
        content
            .navigationTitle(show.name)
            .readableContentWidth()
            .navigationBarTitleDisplayMode(.inline)
            .accessibilityIdentifier(AccessibilityID.ShowDiary.screen)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink(value: PeopleRoute.show(show)) {
                        Label("Open Show", systemImage: ShowDiaryViewConstants.Symbol.openShow)
                    }
                    .accessibilityIdentifier(AccessibilityID.ShowDiary.openShow)
                }
            }
            .task {
                if model == nil { model = data.members.showDiary(of: member.id, showID: show.id, viewer: viewerID) }
                await model?.load()
            }
    }

    @ViewBuilder private var content: some View {
        if let model, model.phase == .loaded {
            diary(model)
        } else if let model, model.phase == .failed {
            LoadFailureView(title: "Couldn't Load This Diary", message: model.loadError, retryID: AccessibilityID.ShowDiary.retry) {
                await model.load()
            }
        } else {
            LoadingIndicator()
        }
    }

    /// One Text with the icon inline, so the date wraps under it at the largest sizes instead of clipping beside it.
    private func rewatchLine(_ rewatch: ShowRewatch) -> some View {
        let date = Text(rewatch.rewatchedAt, format: .dateTime.month(.wide).day().year())
        let icon = Text(Image(systemName: ShowDiaryViewConstants.Symbol.rewatch)).foregroundStyle(Palette.accent)
        return Text("\(icon) Rewatched \(date)")
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(Text("Rewatched \(date)"))
    }

    private func diary(_ model: ShowDiaryModel) -> some View {
        List {
            Section {
                ShowDiaryHeader(show: show, member: member, rating: model.rating?.rating)
            }
            .listRowBackground(Color.clear)
            if model.isEmpty {
                Section {
                    ContentUnavailableView(
                        "Nothing Logged",
                        systemImage: ShowDiaryViewConstants.Symbol.empty,
                        description: Text("@\(member.username) hasn't watched or rated \(show.name) yet.")
                            .foregroundStyle(Palette.secondaryText)
                    )
                }
            }
            if !model.rewatches.isEmpty {
                Section {
                    ForEach(model.rewatches) { rewatch in
                        rewatchLine(rewatch)
                    }
                } header: {
                    SectionTitle("Rewatches")
                }
            }
            if !model.episodes.isEmpty {
                Section {
                    ForEach(model.episodes) { episode in
                        DiaryEpisodeRow(episode: episode, isHidden: isHidden(episode, in: model)) {
                            revealed.insert(episode.key)
                        }
                    }
                } header: {
                    SectionTitle("^[\(model.episodes.count) Episode](inflect: true)")
                }
            }
        }
    }
}

extension ShowDiaryView {
    /// Hide Spoilers holds back the names of episodes past where the viewer is, until one is tapped.
    private func isHidden(_ episode: EpisodeWatched, in model: ShowDiaryModel) -> Bool {
        hidesSpoilers && !revealed.contains(episode.key) && model.mightSpoil(episode)
    }
}

/// The show's poster with whose diary it is and the stars they gave it.
private struct ShowDiaryHeader: View {
    let show: ShowRoute
    let member: MemberRoute
    let rating: Double?

    var body: some View {
        VStack(spacing: Metrics.spacingSmall) {
            PosterImage(path: show.posterPath, size: .w342)
                .frame(width: ShowDiaryViewConstants.posterWidth)
                .shadow(radius: ShowDiaryViewConstants.posterShadow)
            VStack(spacing: Metrics.spacingTiny) {
                Text(show.name)
                    .font(.title2.weight(.bold))
                Text(verbatim: "@\(member.username)")
                    .foregroundStyle(Palette.secondaryText)
            }
            .multilineTextAlignment(.center)
            if let rating {
                StarsLabel(rating: rating)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Palette.accent)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// One watched episode, "S1 · E2 — Pilot" and when; with Hide Spoilers a name past the viewer shows as an eye until tapped.
private struct DiaryEpisodeRow: View {
    let episode: EpisodeWatched
    let isHidden: Bool
    let onReveal: () -> Void

    var body: some View {
        if isHidden {
            Button(action: onReveal) { content }
                .buttonStyle(.plain)
                .accessibilityHint(Text("Shows the episode's name"))
                .accessibilityIdentifier(
                    AccessibilityID.ShowDiary.hiddenEpisode(season: episode.seasonNumber, number: episode.episodeNumber)
                )
        } else {
            content
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            title
                .font(.body)
            when
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(spoken), \(when)"))
    }

    private var name: String? {
        guard let name = episode.episodeName, !name.isEmpty else { return nil }
        return name
    }

    private var title: Text {
        let number = Text("S\(episode.seasonNumber) · E\(episode.episodeNumber)")
        if isHidden {
            let hidden = Text(Image(systemName: ShowDiaryViewConstants.Symbol.hidden)).foregroundStyle(Palette.secondaryText)
            return Text("\(number) — \(hidden)")
        }
        guard let name else { return number }
        return Text("\(number) — \(name)")
    }

    private var spoken: Text {
        let number = Text("Season \(episode.seasonNumber), Episode \(episode.episodeNumber)")
        if isHidden { return Text("\(number), name hidden to avoid spoilers") }
        guard let name else { return number }
        return Text("\(number), \(name)")
    }

    private var when: Text {
        episode.watchedAtUnknown
            ? Text("Watched a while ago")
            : Text("Watched \(episode.watchedAt, format: .relative(presentation: .named))")
    }
}

#Preview {
    let environment = PreviewSamples.environment()
    NavigationStack {
        ShowDiaryView(
            member: PreviewSamples.route,
            show: ShowRoute(id: 0, name: "Severance", posterPath: nil),
            viewerID: PreviewSamples.user.id,
            data: environment.data
        )
    }
}
