import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// Tune Picks: a half sheet that leaves the picks in view, so each change to a genre, how new, or where it streams shows at once.
struct PicksTuneSheet: View {
    let picks: PicksModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                genres
                age
                services
                influences
            }
            .navigationTitle("Tune Picks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Reset") { Task { await picks.reset() } }
                        .disabled(picks.tuning.isUntouched)
                        .accessibilityIdentifier(AccessibilityID.Search.resetPicks)
                }
                ToolbarItem(placement: .confirmationAction) {
                    ConfirmButton(Text("Done")) { dismiss() }
                }
            }
            .sensoryFeedback(.selection, trigger: picks.tuning)
            .motionSensitiveAnimation(.snappy, value: picks.tuning)
        }
        .presentationDetents([.medium, .large])
        .presentationBackgroundInteraction(.enabled(upThrough: .medium))
    }

    /// A section's words in the full text color, since the half sheet is glass over artwork that washes out grey.
    private func caption(_ words: LocalizedStringKey) -> some View {
        Text(words)
            .foregroundStyle(Color.primary)
    }

    /// Every genre as a chip that a tap turns up, then down, then back.
    private var genres: some View {
        Section {
            FlowLayout(spacing: Metrics.spacingXSmall) {
                ForEach(picks.genres, id: \.id) { genre in
                    PickGenreChip(genre: genre, level: picks.tuning.level(of: genre.id)) { Task { await picks.cycle(genre) } }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } header: {
            caption("Genres")
        } footer: {
            caption("Tap once for more, twice for less.")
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
            .accessibilityIdentifier(AccessibilityID.Search.picksAge)
        } header: {
            caption("How New")
        } footer: {
            switch picks.tuning.age {
            case .new: caption("Shows that began in the last year.")
            case .current: caption("Shows in a Top 10, trending, or from the last couple of years.")
            case .any: caption("Older shows too.")
            }
        }
    }

    @ViewBuilder private var services: some View {
        if !picks.streamingServices.isEmpty {
            Section {
                FlowLayout(spacing: Metrics.spacingXSmall) {
                    ForEach(picks.streamingServices, id: \.providerID) { service in
                        Button(ServiceName.display(service.providerName)) {
                            Task { await picks.toggle(service: service.providerName) }
                        }
                        .buttonStyle(.chip(isSelected: picks.tuning.services.contains(service.providerName)))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } header: {
                caption("Streaming On")
            } footer: {
                caption("Choose yours to see only what you can watch.")
            }
        }
    }

    @ViewBuilder private var influences: some View {
        Section {
            NavigationLink {
                PickInfluences(picks: picks)
            } label: {
                LabeledContent("Based On") {
                    Text("^[\(picks.influences.count(where: picks.counts)) Show](inflect: true)")
                }
            }
            .accessibilityIdentifier(AccessibilityID.Search.picksBasedOn)
        } footer: {
            caption("Touch and hold a pick to ask for more or less like it.")
        }
    }
}

/// A genre's chip: filled with an arrow up for more, an arrow down and faded words for less.
private struct PickGenreChip: View {
    let genre: TmdbGenre
    let level: PicksTuning.Level
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            switch level {
            case .usual:
                Text(genre.name)
            case .more:
                Label(genre.name, systemImage: SearchViewConstants.Symbol.moreGenre)
            case .less:
                Label(genre.name, systemImage: SearchViewConstants.Symbol.lessGenre)
                    .foregroundStyle(Palette.secondaryText)
                    .strikethrough()
            }
        }
        .buttonStyle(.chip(isSelected: level == .more))
        .accessibilityLabel(Text(genre.name))
        .accessibilityValue(value)
        .accessibilityHint(Text("Changes how much of it is suggested."))
    }

    private var value: Text {
        switch level {
        case .usual: Text("As usual")
        case .more: Text("More")
        case .less: Text("Less")
        }
    }
}

/// The shows behind the picks: what the member asked for more or less like, then what they watched, each with a switch.
private struct PickInfluences: View {
    let picks: PicksModel

    var body: some View {
        Form {
            asked("More Like", picks.tuning.moreLike)
            asked("Less Like", picks.tuning.lessLike)
            Section {
                ForEach(picks.influences, id: \.id) { show in
                    Toggle(isOn: Binding { picks.counts(show) } set: { _ in Task { await picks.toggle(influence: show) } }) {
                        row(show)
                    }
                }
            } header: {
                Text("Watched and Rated")
            } footer: {
                Text("Turn off a show that shouldn't shape your picks, like one someone else watched.")
            }
        }
        .navigationTitle("Based On")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private func asked(_ title: LocalizedStringKey, _ shows: [ShowRef]) -> some View {
        if !shows.isEmpty {
            Section(title) {
                ForEach(shows, id: \.id) { show in
                    HStack {
                        row(show)
                        Spacer()
                        Button("Remove \(show.name)", systemImage: SearchViewConstants.Symbol.clear) {
                            Task { await picks.forget(show) }
                        }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                    }
                }
            }
        }
    }

    private func row(_ show: ShowRef) -> some View {
        HStack(spacing: Metrics.spacingSmall) {
            PosterImage(path: show.posterPath, size: .w154, compact: true)
                .frame(width: SearchViewConstants.influencePosterWidth)
            Text(show.name)
        }
    }
}

#Preview {
    @Previewable @State var search = PreviewSamples.searchModel
    @Previewable @State var picks = PreviewSamples.picks
    PicksTuneSheet(picks: picks)
        .task { await PreviewSamples.fill(picks, from: search) }
}
