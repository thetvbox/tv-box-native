import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxImport

/// What the review can do: import, start again, read a show as another, add a named show's episodes, or leave one out.
struct ImportReviewActions {
    let save: (UndatedChoice) -> Void
    let chooseAnother: () -> Void
    let choose: (ShowRef, ReviewedShow) -> Void
    let confirm: (ReviewedShow) -> Void
    let addAll: (ReviewedShow) -> Void
    let remove: (ReviewedShow) -> Void
}

/// What will come in, show by show; unclear matches are marked to check, and episodes without dates are asked about once.
struct ImportReviewList: View {
    let review: ImportReview
    let isImporting: Bool
    let actions: ImportReviewActions
    @State private var askingAboutDates = false
    @State private var choosingDay = false
    @State private var day = Date.now

    var body: some View {
        List {
            summary
            Section {
                ForEach(review.shows) { show in
                    ImportShowRow(show: show, actions: actions)
                }
            } header: {
                SectionTitle("Shows")
            }
            if !review.mentioned.isEmpty {
                ImportMentionedSection(shows: review.mentioned, actions: actions)
            }
            if !review.unmatched.isEmpty {
                notFound
            }
        }
        .safeAreaInset(edge: .bottom) { importButton }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Start Over", action: actions.chooseAnother)
                    .disabled(isImporting)
                    .accessibilityIdentifier(AccessibilityID.ImportHistory.chooseAnother)
            }
        }
        .confirmationDialog(undatedQuestion, isPresented: $askingAboutDates, titleVisibility: .visible) {
            Button("Mark as Date Unknown") { actions.save(.dateUnknown) }
            Button("Choose a Date…") { choosingDay = true }
        } message: {
            Text("They'll count under Date Unknown in Watch Time, or on the day you choose.")
        }
        .sheet(isPresented: $choosingDay) {
            ImportDayPicker(day: $day, count: review.undatedCount) { actions.save(.day(day)) }
        }
    }

    private var summary: some View {
        Section {
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text("^[\(review.episodeCount) episode](inflect: true) from ^[\(review.shows.count) show](inflect: true)")
                    .font(.title3.weight(.bold))
                if let name = review.source.name {
                    Text("From \(name)")
                        .foregroundStyle(Palette.secondaryText)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(AccessibilityID.ImportHistory.summary)
        } footer: {
            Text("Every show and episode was checked against TMDB. Episodes you've already logged keep their own dates.")
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private var notFound: some View {
        Section {
            ForEach(review.unmatched, id: \.self) { title in
                Label(title, systemImage: ImportViewConstants.Symbol.notFound)
                    .foregroundStyle(Palette.secondaryText)
            }
        } header: {
            SectionTitle("Not Found")
        } footer: {
            Text("TMDB has no show by these names, so they're left out.")
                .foregroundStyle(Palette.secondaryText)
        }
        .accessibilityIdentifier(AccessibilityID.ImportHistory.notFound)
    }

    private var importButton: some View {
        AdaptiveGlassGroup {
            GlassActionButton(
                title: "Import ^[\(review.episodeCount) Episode](inflect: true)",
                style: .prominent,
                isBusy: isImporting,
                action: startImport
            )
            .disabled(review.shows.isEmpty)
            .accessibilityIdentifier(AccessibilityID.ImportHistory.save)
        }
        .padding(.horizontal, Metrics.spacingLarge)
        .padding(.bottom, Metrics.spacingSmall)
    }

    /// The dialog's title takes plain text, so the count's grammar is worked out first.
    private var undatedQuestion: Text {
        Text(AttributedString(localized: "No watch date for ^[\(review.undatedCount) episode](inflect: true)"))
    }

    /// Asks about dates only when some episodes have none.
    private func startImport() {
        if review.undatedCount > 0 { askingAboutDates = true } else { actions.save(.dateUnknown) }
    }
}

/// One show coming in: its poster, name, and episodes; an unclear match offers the other shows the name could mean.
private struct ImportShowRow: View {
    let show: ReviewedShow
    let actions: ImportReviewActions
    @ScaledMetric(relativeTo: .body) private var posterWidth = ImportViewConstants.rowPosterWidth

    var body: some View {
        HStack(spacing: Metrics.spacingMedium) {
            PosterImage(path: show.show.posterPath, size: .w92, compact: true)
                .frame(width: posterWidth)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(verbatim: show.show.name)
                    .font(.body.weight(.semibold))
                detail
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
            }
            Spacer(minLength: 0)
            if show.isUncertain {
                Menu {
                    Button("\(show.show.name) Is Right") { actions.confirm(show) }
                    Section("Did You Mean") {
                        ForEach(show.alternatives, id: \.id) { other in
                            Button(other.name) { actions.choose(other, show) }
                        }
                    }
                    Button("Leave Out", role: .destructive) { actions.remove(show) }
                } label: {
                    Label("Check", systemImage: ImportViewConstants.Symbol.uncertain)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Palette.accent)
                }
                .accessibilityIdentifier(AccessibilityID.ImportHistory.check(show.id))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityID.ImportHistory.show(show.id))
        .swipeActions {
            Button("Leave Out", systemImage: ImportViewConstants.Symbol.remove, role: .destructive) { actions.remove(show) }
        }
    }

    private var detail: Text {
        let undated = show.undatedCount
        return undated == 0
            ? Text("^[\(show.episodes.count) episode](inflect: true)")
            : Text("^[\(show.episodes.count) episode](inflect: true), \(undated) without a date")
    }
}

/// Shows named without episodes, such as titles in a screenshot, each with a button to add every episode that has aired.
private struct ImportMentionedSection: View {
    let shows: [ReviewedShow]
    let actions: ImportReviewActions

    var body: some View {
        Section {
            ForEach(shows) { show in
                HStack {
                    Text(verbatim: show.show.name)
                    Spacer()
                    Button("Add All Episodes", systemImage: ImportViewConstants.Symbol.addAll) { actions.addAll(show) }
                        .labelStyle(.iconOnly)
                        .font(.title3)
                        .accessibilityIdentifier(AccessibilityID.ImportHistory.addAll(show.id))
                }
            }
        } header: {
            SectionTitle("Named Without Episodes")
        } footer: {
            Text("Tap + to add every episode that has aired, or leave them out.")
                .foregroundStyle(Palette.secondaryText)
        }
    }
}

/// The day to give episodes that came without one, on iOS's own calendar.
private struct ImportDayPicker: View {
    @Binding var day: Date
    let count: Int
    let onChoose: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            DatePicker("Watched On", selection: $day, in: ...Date.now, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .padding(.horizontal, Metrics.spacingMedium)
                .navigationTitle("^[\(count) Episode](inflect: true)")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Import") {
                            dismiss()
                            onChoose()
                        }
                        .accessibilityIdentifier(AccessibilityID.ImportHistory.importOnDay)
                    }
                }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    let imported = ImportedShowID(tmdb: nil, tvdb: nil, title: "Severance")
    let show = ReviewedShow(
        show: ShowRef(id: OfflineConstants.Watching.severance, name: "Severance", posterPath: nil),
        totalEpisodes: nil,
        episodes: [ImportedEpisode(show: imported, season: 1, episode: 1, watchedAt: nil, runtimeMinutes: nil)],
        alternatives: [ShowRef(id: 2, name: "Severance (2006)", posterPath: nil)]
    )
    ImportReviewList(
        review: ImportReview(source: .tvTime, shows: [show], unmatched: ["Hometown Cha-Cha-Cha"]),
        isImporting: false,
        actions: ImportReviewActions(
            save: { _ in }, chooseAnother: {}, choose: { _, _ in }, confirm: { _ in }, addAll: { _ in }, remove: { _ in }
        )
    )
}
