import SwiftUI
import TVBoxActivity
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// The feed's filter button, filled while filters are on, opening the filters in a sheet like Mail's.
struct ActivityFilterButton: View {
    let model: ActivityModel
    @State private var showing = false

    var body: some View {
        Button {
            showing = true
        } label: {
            Label(
                model.isFiltering ? "Filters On" : "Filter",
                systemImage: model.isFiltering ? ActivityViewConstants.Symbol.filterOn : ActivityViewConstants.Symbol.filter
            )
        }
        .disabled(model.people.isEmpty)
        .accessibilityIdentifier(AccessibilityID.Activity.filters)
        .sheet(isPresented: $showing) {
            ActivityFilterSheet(model: model)
        }
    }
}

/// People by face and the genres of what friends watch, each picked with a tap, Clear All at the top once something is.
struct ActivityFilterSheet: View {
    let model: ActivityModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    PeopleGrid(model: model)
                } header: {
                    SectionTitle("People")
                }
                if !model.genres.isEmpty {
                    Section {
                        ChoiceChips(choices: model.genres.map(choice), chosen: Set(model.selectedGenres.map(String.init))) { choice in
                            guard let genre = model.genres.first(where: { String($0.id) == choice.id }) else { return }
                            model.toggle(genre: genre.id)
                        }
                    } header: {
                        SectionTitle("Genres Being Watched")
                    } footer: {
                        Text("Genres narrow Watching Now.")
                    }
                }
            }
            .navigationTitle("Filter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if model.isFiltering {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Clear All") { model.clearFilters() }
                            .accessibilityIdentifier(AccessibilityID.Activity.clearFilters)
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    ConfirmButton(Text("Done")) { dismiss() }
                }
            }
            .sensoryFeedback(.selection, trigger: model.selectedPeople.count + model.selectedGenres.count)
            .motionSensitiveAnimation(.snappy, value: model.isFiltering)
        }
        .presentationDetents([.medium, .large])
    }

    private func choice(_ genre: ActivityGenre) -> Choice {
        Choice(id: String(genre.id), title: genre.genre.name, symbol: GenreSymbol.name(for: genre.genre))
    }
}

/// Everyone with something in the feed, by face and first name; the picked ones get a ring and a check, and the rest step back.
private struct PeopleGrid: View {
    let model: ActivityModel
    @ScaledMetric(relativeTo: .caption) private var width = ShowsViewConstants.serviceTileWidth

    var body: some View {
        TileGrid(minimumWidth: width, spacing: Metrics.spacingXSmall, rowSpacing: Metrics.spacingMedium) {
            ForEach(model.people) { person in
                face(person)
            }
        }
        .padding(.vertical, Metrics.spacingXSmall)
        .motionSensitiveAnimation(.snappy, value: model.selectedPeople)
    }

    private func face(_ person: ActivityPerson) -> some View {
        let isPicked = model.selectedPeople.contains(person.id)
        let name = model.displayName(of: person.id, fallback: person.member.username)
        return Button { model.toggle(person: person.id) } label: {
            VStack(spacing: Metrics.spacingXSmall) {
                ActorMonogram(id: person.id, model: model, size: ShowsViewConstants.serviceLogoSize)
                    .opacity(isPicked || model.selectedPeople.isEmpty ? 1 : ShowsViewConstants.unchosenOpacity)
                    .chosenMark(isPicked, in: .circle)
                Text(name)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color.primary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(Text(name))
        .accessibilityAddTraits(isPicked ? .isSelected : [])
        .accessibilityIdentifier(AccessibilityID.Choice.person(name))
    }
}

/// The filters on, as chips over the feed: Clear All first, then each person and genre with a ✕ that takes it off.
struct ActivityFilterChips: View {
    let model: ActivityModel

    var body: some View {
        ChipRow {
            Button("Clear All", systemImage: ActivityViewConstants.Symbol.clearFilters) { model.clearFilters() }
                .buttonStyle(.chip)
                .accessibilityIdentifier(AccessibilityID.Activity.clearChips)
            ForEach(model.people.filter { model.selectedPeople.contains($0.id) }) { person in
                chip(Text(model.displayName(of: person.id, fallback: person.member.username))) { model.toggle(person: person.id) }
            }
            ForEach(model.genres.filter { model.selectedGenres.contains($0.id) }) { genre in
                chip(Text(genre.genre.name)) { model.toggle(genre: genre.id) }
            }
        }
        .pageMargins()
        .motionSensitiveAnimation(.snappy, value: model.selectedPeople.count + model.selectedGenres.count)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.Activity.appliedFilters)
    }

    private func chip(_ title: Text, remove: @escaping () -> Void) -> some View {
        Button(action: remove) {
            Label { title } icon: { Image(systemName: ActivityViewConstants.Symbol.removeFilter) }
                .labelStyle(TrailingSymbolLabelStyle())
        }
        .buttonStyle(.chip)
        .accessibilityLabel(Text("Remove \(title)"))
    }
}

#Preview("Sheet") {
    @Previewable @State var model = PreviewSamples.activity
    ActivityFilterSheet(model: model)
        .task { await model.load() }
}

#Preview("Chips") {
    @Previewable @State var model = PreviewSamples.activity
    ActivityFilterChips(model: model)
        .task {
            await model.load()
            model.choose(.everyone)
            if let first = model.people.first { model.toggle(person: first.id) }
        }
}
