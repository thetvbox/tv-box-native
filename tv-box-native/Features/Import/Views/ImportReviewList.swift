import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxImport

/// What came in, show by show: ready to add, still to be asked about, for later, and names to look for; nothing that isn't a show.
struct ImportReviewList: View {
    let model: ImportModel
    let review: ImportReview
    let isImporting: Bool
    let onFind: (MissingShow?) -> Void
    @State private var seasonsOf: ShownSeasons?

    var body: some View {
        List {
            ImportSummary(review: review)
            if !review.shows.isEmpty {
                Section {
                    ForEach(review.shows) { show in
                        ImportShowRow(model: model, show: show) { seasonsOf = ShownSeasons(id: show.id) }
                    }
                } header: {
                    SectionTitle("Watched")
                }
            }
            if !review.undecided.isEmpty {
                ImportUndecidedSection(model: model, shows: review.undecided) { seasonsOf = ShownSeasons(id: $0.id) }
            }
            if !review.forLater.isEmpty { forLater }
            if !review.missing.isEmpty { missing }
            Section {
                Button("Add Another Show", systemImage: ImportViewConstants.Symbol.find) { onFind(nil) }
                    .accessibilityIdentifier(AccessibilityID.ImportHistory.addAnother)
            }
        }
        .motionSensitiveAnimation(.snappy, value: review)
        .safeAreaInset(edge: .bottom) { importButton }
        .sheet(item: $seasonsOf) { SeasonPickerSheet(model: model, showID: $0.id) }
    }

    private var forLater: some View {
        Section {
            ForEach(review.forLater) { show in
                ImportShowLine(show: show) { Text("Saved for later") }
                    .swipeActions { LeaveOutButton { model.remove(show) } }
            }
        } header: {
            SectionTitle("Watchlist")
        }
    }

    private var missing: some View {
        Section {
            ForEach(review.missing) { name in
                HStack(spacing: Metrics.spacingSmall) {
                    Text(verbatim: name.title)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button("Find") { onFind(name) }
                        .buttonStyle(.chip)
                        .accessibilityLabel(Text("Find \(name.title)"))
                        .accessibilityIdentifier(AccessibilityID.ImportHistory.find(name.title))
                }
            }
        } header: {
            SectionTitle("Couldn't Find")
        } footer: {
            Text("TMDB has no show by these names. Tap Find to pick the right one, or leave them out.")
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private var importButton: some View {
        AdaptiveGlassGroup {
            ImportButton(model: model, title: action, isImporting: isImporting)
                .disabled(!review.isReady)
        }
        .padding(.horizontal, Metrics.spacingLarge)
        .padding(.bottom, Metrics.spacingSmall)
        .frame(maxWidth: Metrics.formMaxWidth)
    }

    private var action: LocalizedStringKey {
        if review.episodeCount > 0 { return "Import ^[\(review.episodeCount) Episode](inflect: true)" }
        return review.forLater.isEmpty ? "Import" : "Add ^[\(review.forLater.count) Show](inflect: true) to Watchlist"
    }
}

/// The show whose seasons are open on a sheet.
private struct ShownSeasons: Identifiable {
    let id: Int
}

/// How much came in and from where, and what was left out for not being TV.
private struct ImportSummary: View {
    let review: ImportReview

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                found
                    .font(.title3.weight(.bold))
                    .contentTransition(.numericText())
                if let name = review.source.name {
                    Text("From \(name)")
                        .foregroundStyle(Palette.secondaryText)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(AccessibilityID.ImportHistory.summary)
        } footer: {
            note
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private var found: Text {
        let named = review.undecided.count + review.forLater.count
        if review.shows.isEmpty {
            return named == 0 ? Text("Nothing Matched Yet") : Text("Found ^[\(named) show](inflect: true)")
        }
        return Text("^[\(review.episodeCount) episode](inflect: true) from ^[\(review.shows.count) show](inflect: true)")
    }

    /// Nothing about dates while there's no episode to have one.
    private var note: Text {
        let kept = review.shows.isEmpty ? Text(verbatim: "") : Text("Episodes you've already logged keep their own dates.")
        guard review.leftOut > 0 else { return kept }
        return Text("Left out ^[\(review.leftOut) title](inflect: true) with no TV episode, such as movies. \(kept)")
    }
}

/// Shows that were only named, each asking how much has been seen, or all of them at once.
private struct ImportUndecidedSection: View {
    let model: ImportModel
    let shows: [ReviewedShow]
    let onChooseSeasons: (ReviewedShow) -> Void

    var body: some View {
        Section {
            ForEach(shows) { show in
                HStack(spacing: Metrics.spacingSmall) {
                    ImportShowLine(show: show) { facts(of: show) }
                    Menu("Add") {
                        choices(for: [show])
                        Button("Choose Seasons…", systemImage: ImportViewConstants.Symbol.seasons) { onChooseSeasons(show) }
                        LeaveOutButton { model.remove(show) }
                    }
                    .buttonStyle(.chip)
                    .accessibilityLabel(Text("Add \(show.show.name)"))
                    .accessibilityIdentifier(AccessibilityID.ImportHistory.add(show.id))
                }
                .swipeActions { LeaveOutButton { model.remove(show) } }
            }
        } header: {
            HStack {
                SectionTitle("How Much Have You Seen?")
                    .frame(maxWidth: .infinity, alignment: .leading)
                if shows.count > 1 {
                    Menu("All") { choices(for: shows) }
                        // iOS 18 writes a header in capitals, and the menu inside it too.
                        .textCase(nil)
                        .accessibilityLabel(Text("Add All of These"))
                        .accessibilityIdentifier(AccessibilityID.ImportHistory.addEvery)
                }
            }
        } footer: {
            Text("Any you don't answer are left out.")
                .foregroundStyle(Palette.secondaryText)
        }
    }

    @ViewBuilder private func choices(for shows: [ReviewedShow]) -> some View {
        Button("Every Episode", systemImage: ImportViewConstants.Symbol.everyEpisode) { Task { await model.addAllEpisodes(of: shows) } }
        Button("Add to Watchlist", systemImage: ImportViewConstants.Symbol.watchlist) { model.saveForLater(shows) }
    }

    private func facts(of show: ReviewedShow) -> Text {
        let seasons = Text("^[\(show.seasons.count) season](inflect: true)")
        return show.year.map { Text("\(String($0)) · \(seasons)") } ?? seasons
    }
}

/// One show coming in; tapping it opens its seasons, unless it's an unclear match, which first asks which show it is.
private struct ImportShowRow: View {
    let model: ImportModel
    let show: ReviewedShow
    let onChooseSeasons: () -> Void

    var body: some View {
        Group {
            if show.isUncertain {
                HStack(spacing: Metrics.spacingSmall) {
                    line
                    check
                }
            } else {
                Button(action: onChooseSeasons) {
                    HStack(spacing: Metrics.spacingSmall) {
                        line
                        Image(systemName: ImportViewConstants.Symbol.open)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Palette.secondaryText)
                            .accessibilityHidden(true)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(AccessibilityID.ImportHistory.show(show.id))
            }
        }
        .swipeActions { LeaveOutButton { model.remove(show) } }
    }

    private var line: some View {
        ImportShowLine(show: show) { detail }
            .accessibilityIdentifier(AccessibilityID.ImportHistory.show(show.id))
    }

    private var check: some View {
        Menu {
            Button("\(show.show.name) Is Right") { model.confirm(show) }
            Section("Did You Mean") {
                ForEach(show.alternatives, id: \.id) { other in
                    Button(other.name) { Task { await model.choose(other, for: show) } }
                }
            }
            LeaveOutButton { model.remove(show) }
        } label: {
            Label("Check", systemImage: ImportViewConstants.Symbol.uncertain)
        }
        .buttonStyle(.chip)
        .accessibilityLabel(Text("Check \(show.show.name)"))
        .accessibilityIdentifier(AccessibilityID.ImportHistory.check(show.id))
    }

    private var detail: Text {
        let episodes = Text("^[\(show.episodes.count) episode](inflect: true)")
        return switch show.undatedCount {
        case 0: episodes
        case show.episodes.count: Text("\(episodes), no dates")
        default: Text("\(episodes), \(show.undatedCount) without a date")
        }
    }
}

/// A show's poster and name over a line about it.
private struct ImportShowLine: View {
    let show: ReviewedShow
    @ViewBuilder let detail: Text
    @ScaledMetric(relativeTo: .body) private var posterWidth = ImportViewConstants.rowPosterWidth
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Metrics.spacingMedium) {
            // The largest text needs the poster's room to keep the name's words whole.
            if !typeSize.isAccessibilitySize {
                PosterImage(path: show.show.posterPath, size: .w92, compact: true)
                    .frame(width: posterWidth)
            }
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(verbatim: show.show.name)
                    .textRole(.rowTitle)
                detail
                    .textRole(.rowDetail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Takes a show out of the import, from a menu or a swipe.
private struct LeaveOutButton: View {
    let action: () -> Void

    var body: some View {
        Button("Leave Out", systemImage: ImportViewConstants.Symbol.remove, role: .destructive, action: action)
    }
}

#Preview {
    let watched = ImportedShowID(tmdb: nil, tvdb: nil, title: "Severance")
    let severance = ReviewedShow(
        show: ShowRef(id: OfflineConstants.Watching.severance, name: "Severance", posterPath: nil),
        seasons: [ReviewedSeason(number: 1, posterPath: nil, episodeCount: 9)],
        episodes: [ImportedEpisode(show: watched, season: 1, episode: 1, watchedAt: nil, runtimeMinutes: nil)],
        alternatives: [ShowRef(id: 2, name: "Severance (2006)", posterPath: nil)]
    )
    let you = ReviewedShow(show: ShowRef(id: 1, name: "You", posterPath: nil), seasons: [], episodes: [])
    ImportReviewList(
        model: PreviewSamples.importer,
        review: ImportReview(source: .tvTime, shows: [severance, you], missing: [MissingShow(title: "Hometown Cha-Cha-Cha")], leftOut: 12),
        isImporting: false,
        onFind: { _ in }
    )
}
