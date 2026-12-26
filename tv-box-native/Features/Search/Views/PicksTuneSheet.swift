import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// Tune Picks: the picks stay in view at the top and rearrange as genres, how new, and services change below.
struct PicksTuneSheet: View {
    let picks: PicksModel
    @State private var showsEveryGenre = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PreviewedForm {
                PicksPreview(picks: picks)
            } content: {
                genres
                age
                services
                influences
            }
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
        }
    }

    /// The genres the member watches most, then every other one on request.
    private var genres: some View {
        Section {
            ForEach(showsEveryGenre ? picks.genres : picks.mainGenres, id: \.id) { genre in
                PickGenreRow(genre: genre, picks: picks)
            }
            if !showsEveryGenre {
                ShowAllButton("All Genres") { showsEveryGenre = true }
                    .accessibilityIdentifier(AccessibilityID.Search.allGenres)
            }
        } header: {
            SectionTitle("Genres")
        } footer: {
            Text("Each bar shows how much a genre counts toward your picks.")
                .foregroundStyle(Palette.secondaryText)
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
            SectionTitle("How New")
        } footer: {
            Group {
                switch picks.tuning.age {
                case .new: Text("Shows that began in the last year.")
                case .current: Text("Shows in a Top 10, trending, or from the last couple of years.")
                case .any: Text("Older shows too.")
                }
            }
            .foregroundStyle(Palette.secondaryText)
        }
    }

    @ViewBuilder private var services: some View {
        if !picks.streamingServices.isEmpty {
            Section {
                ServiceGrid(services: offered, chosen: picks.tuning.services) { service in
                    Task { await picks.toggle(service: service.id) }
                }
            } header: {
                SectionTitle("Your Services")
            } footer: {
                (chosenServices.isEmpty
                    ? Text("Choose yours to see only what you can watch.")
                    : Text("Only shows on \(chosenServices.formatted(.list(type: .or)))."))
                    .foregroundStyle(Palette.secondaryText)
            }
        }
    }

    private var offered: [ServiceOption] {
        picks.streamingServices.map {
            ServiceOption(id: $0.providerName, name: ServiceName.short($0.providerName), logoPath: $0.logoPath)
        }
    }

    private var chosenServices: [String] {
        offered.filter { picks.tuning.services.contains($0.id) }.map(\.name)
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
                    PosterFan(shows: counted)
                    Text("^[\(counted.count) Show](inflect: true)")
                        .foregroundStyle(Palette.secondaryText)
                }
            }
            .accessibilityIdentifier(AccessibilityID.Search.picksBasedOn)
        } footer: {
            Text("In Search, touch and hold a pick to ask for more or less like it.")
                .foregroundStyle(Palette.secondaryText)
        }
    }
}

#Preview {
    @Previewable @State var search = PreviewSamples.searchModel
    @Previewable @State var picks = PreviewSamples.picks
    PicksTuneSheet(picks: picks)
        .task { await PreviewSamples.fill(picks, from: search) }
}
