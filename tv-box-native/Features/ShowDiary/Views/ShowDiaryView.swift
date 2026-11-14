import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// One member's history with one show: the poster and their rating up top, then their rewatches and every episode, newest first.
struct ShowDiaryView: View {
    let member: MemberRoute
    let show: ShowRoute
    let data: DataServices
    @State private var model: ShowDiaryModel?

    var body: some View {
        content
            .navigationTitle(show.name)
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
                if model == nil { model = data.members.showDiary(of: member.id, showID: show.id) }
                await model?.load()
            }
    }

    @ViewBuilder private var content: some View {
        if let model, model.phase == .loaded {
            diary(model)
        } else if let model, model.phase == .failed {
            ContentUnavailableView {
                Label("Couldn't Load This Diary", systemImage: AppSymbols.warning)
            } description: {
                model.loadError.map { Text($0) } ?? Text("Check your connection and try again.")
            } actions: {
                Button("Try Again") { Task { await model.load() } }
                    .buttonStyle(.glass)
                    .accessibilityIdentifier(AccessibilityID.ShowDiary.retry)
            }
        } else {
            ProgressView()
                .controlSize(.large)
        }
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
                    )
                }
            }
            if !model.rewatches.isEmpty {
                Section {
                    ForEach(model.rewatches) { rewatch in
                        Label {
                            Text("Rewatched \(rewatch.rewatchedAt, format: .dateTime.month(.wide).day().year())")
                        } icon: {
                            Image(systemName: ShowDiaryViewConstants.Symbol.rewatch)
                                .foregroundStyle(Palette.accent)
                        }
                    }
                } header: {
                    SectionTitle("Rewatches")
                }
            }
            if !model.episodes.isEmpty {
                Section {
                    ForEach(model.episodes) { episode in
                        DiaryEpisodeRow(episode: episode)
                    }
                } header: {
                    SectionTitle("^[\(model.episodes.count) Episode](inflect: true)")
                }
            }
        }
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

/// One watched episode: "S1 · E2 — Pilot" and when, or that it was watched a while ago; VoiceOver hears it in full words.
private struct DiaryEpisodeRow: View {
    let episode: EpisodeWatched

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            title
                .font(.body)
            when
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(spoken), \(when)"))
    }

    private var title: Text {
        guard let name = episode.episodeName, !name.isEmpty else {
            return Text("S\(episode.seasonNumber) · E\(episode.episodeNumber)")
        }
        return Text("S\(episode.seasonNumber) · E\(episode.episodeNumber) — \(name)")
    }

    private var spoken: Text {
        guard let name = episode.episodeName, !name.isEmpty else {
            return Text("Season \(episode.seasonNumber), Episode \(episode.episodeNumber)")
        }
        return Text("Season \(episode.seasonNumber), Episode \(episode.episodeNumber), \(name)")
    }

    private var when: Text {
        episode.watchedAtUnknown
            ? Text("Watched a while ago")
            : Text("Watched \(episode.watchedAt, format: .relative(presentation: .named))")
    }
}

#Preview {
    let environment = AppEnvironment(mode: .uiTest(.watching))
    NavigationStack {
        ShowDiaryView(
            member: MemberRoute(id: AppUser.sample().id, username: AppUser.sample().username),
            show: ShowRoute(id: 0, name: "Severance", posterPath: nil),
            data: environment.data
        )
    }
}
