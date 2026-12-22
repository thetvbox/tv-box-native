import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// Every streaming service in the member's region, searchable, to set where the show streams for the whole group.
struct ProviderPickerSheet: View {
    let model: ShowDetailModel
    @State private var filter = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if model.streamingOverride != nil {
                    Section {
                        Button("Use TMDB's Answer", systemImage: ShowDetailViewConstants.Symbol.rewatch) {
                            Task { await model.clearProvider() }
                            dismiss()
                        }
                    }
                }
                if showsPopular {
                    Section {
                        ServiceGrid(services: model.popularChoices.map(option), chosen: current, fadesOthers: false) { service in
                            guard let choice = model.popularChoices.first(where: { $0.name == service.id }) else { return }
                            choose(choice)
                        }
                    } header: {
                        SectionTitle("Popular")
                    } footer: {
                        reach
                    }
                }
                Section {
                    ForEach(listed, id: \.name) { choice in
                        Button {
                            choose(choice)
                        } label: {
                            HStack(spacing: Metrics.spacingSmall) {
                                ProviderLogo(path: choice.logoPath)
                                Text(ServiceName.display(choice.name))
                                    .foregroundStyle(Color.primary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                if choice.name == model.provider?.name {
                                    Image(systemName: ShowDetailViewConstants.Symbol.listChecked)
                                        .foregroundStyle(Palette.accent)
                                        .accessibilityLabel("Current")
                                }
                            }
                        }
                    }
                } header: {
                    if showsPopular, !listed.isEmpty { SectionTitle("All Services") }
                } footer: {
                    if !showsPopular { reach }
                }
            }
            .overlay {
                if let message = model.providerChoicesError {
                    ContentUnavailableView {
                        Label("Couldn't Load Services", systemImage: AppSymbols.warning)
                    } description: {
                        Text(message)
                            .foregroundStyle(Palette.secondaryText)
                    } actions: {
                        Button("Try Again") { Task { await model.loadProviderChoices() } }
                            .secondaryActionStyle()
                            .accessibilityIdentifier(AccessibilityID.ShowDetail.retryProviders)
                    }
                } else if model.providerChoices == nil {
                    ProgressView()
                } else if model.providerChoices?.isEmpty == true {
                    ContentUnavailableView(
                        "No Services Listed",
                        systemImage: ShowDetailViewConstants.Symbol.streaming,
                        description: Text("TMDB lists no streaming services where you are.")
                            .foregroundStyle(Palette.secondaryText)
                    )
                } else if listed.isEmpty, !showsPopular {
                    ContentUnavailableView.search(text: filter)
                }
            }
            .searchable(text: $filter, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("Services"))
            .navigationTitle("Where to Watch")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    CloseButton { dismiss() }
                }
            }
            .task { await model.loadProviderChoices() }
        }
    }

    private var reach: some View {
        Text("This changes where the show streams for everyone in your group.")
    }

    private func choose(_ choice: ProviderChoice) {
        Task { await model.chooseProvider(choice) }
        dismiss()
    }

    private var current: Set<String> {
        model.provider.map { [$0.name] } ?? []
    }

    private func option(_ choice: ProviderChoice) -> ServiceOption {
        ServiceOption(id: choice.name, name: ServiceName.short(choice.name), logoPath: choice.logoPath)
    }

    /// The popular ones lead until something is typed, which looks through every service instead.
    private var showsPopular: Bool {
        query.isEmpty && !model.popularChoices.isEmpty
    }

    private var query: String { filter.trimmingCharacters(in: .whitespaces) }

    /// Every service by name, leaving out the popular ones while they're shown above.
    private var listed: [ProviderChoice] {
        let shown = showsPopular ? Set(model.popularChoices.map(\.name)) : []
        return (model.providerChoices ?? [])
            .filter { !shown.contains($0.name) && (query.isEmpty || $0.name.localizedStandardContains(query)) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    ProviderPickerSheet(model: model)
    .task { await model.load() }
}
