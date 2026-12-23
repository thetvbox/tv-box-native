import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxImport

/// Finding a show by name, for one the import missed, read wrong, or never saw.
struct FindShowSheet: View {
    let model: ImportModel
    /// The name it stands in for, which starts the search, or nil for one more show.
    let missing: MissingShow?
    let onPick: (ShowRef) -> Void
    @State private var query: String
    @State private var results: [TmdbShowSummary] = []
    @State private var hasFailed = false
    @State private var searched: String?
    @State private var attempt = 0
    @Environment(\.dismiss) private var dismiss

    init(model: ImportModel, missing: MissingShow? = nil, onPick: @escaping (ShowRef) -> Void) {
        self.model = model
        self.missing = missing
        self.onPick = onPick
        _query = State(initialValue: missing?.title ?? "")
    }

    var body: some View {
        NavigationStack {
            List(results) { show in
                Button {
                    onPick(show.ref)
                    dismiss()
                } label: {
                    row(show)
                }
                .accessibilityIdentifier(AccessibilityID.ImportHistory.result(show.id))
            }
            .listStyle(.plain)
            .overlay { status }
            .navigationTitle("Find a Show")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("Show name"))
            .autocorrectionDisabled()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .task(id: "\(query) \(attempt)") { await search() }
        }
    }

    private func row(_ show: TmdbShowSummary) -> some View {
        HStack(spacing: Metrics.spacingMedium) {
            PosterImage(path: show.posterPath, size: .w92, compact: true)
                .frame(width: ImportViewConstants.rowPosterWidth)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(verbatim: show.name)
                    .textRole(.rowTitle)
                if let year = show.firstYear {
                    Text(verbatim: String(year))
                        .textRole(.rowDetail)
                }
            }
        }
        .foregroundStyle(Color.primary)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var status: some View {
        if hasFailed {
            LoadFailureView(
                title: "Couldn't Search", message: nil, retryID: AccessibilityID.ImportHistory.searchAgain
            ) { attempt += 1 }
        } else if results.isEmpty, let searched, !searched.isEmpty {
            ContentUnavailableView.search(text: searched)
        }
    }

    /// Waits for a pause in typing, then asks TMDB.
    private func search() async {
        let name = query.trimmingCharacters(in: .whitespaces)
        try? await Task.sleep(for: ImportViewConstants.typingPause)
        guard !Task.isCancelled else { return }
        do {
            results = name.isEmpty ? [] : try await model.search(name)
            hasFailed = false
        } catch {
            guard !Task.isCancelled else { return }
            hasFailed = true
        }
        searched = name
    }
}

#Preview {
    FindShowSheet(model: PreviewSamples.importer) { _ in }
}
