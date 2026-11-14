import SwiftUI
import TVBoxCore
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
                Section {
                    ForEach(choices, id: \.name) { choice in
                        Button {
                            Task { await model.chooseProvider(choice) }
                            dismiss()
                        } label: {
                            HStack(spacing: Metrics.spacingSmall) {
                                ProviderLogo(path: choice.logoPath)
                                Text(choice.name)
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
                } footer: {
                    Text("This changes where the show streams for everyone in your group.")
                }
            }
            .overlay {
                if let message = model.providerChoicesError {
                    ContentUnavailableView {
                        Label("Couldn't Load Services", systemImage: AppSymbols.warning)
                    } description: {
                        Text(message)
                    } actions: {
                        Button("Try Again") { Task { await model.loadProviderChoices() } }
                            .buttonStyle(.glass)
                            .accessibilityIdentifier(AccessibilityID.ShowDetail.retryProviders)
                    }
                } else if model.providerChoices.isEmpty {
                    ProgressView()
                } else if choices.isEmpty {
                    ContentUnavailableView.search(text: filter)
                }
            }
            .searchable(text: $filter, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("Services"))
            .navigationTitle("Where to Watch")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .task { await model.loadProviderChoices() }
        }
    }

    private var choices: [ProviderChoice] {
        let query = filter.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return model.providerChoices }
        return model.providerChoices.filter { $0.name.localizedStandardContains(query) }
    }
}

#Preview {
    @Previewable @State var model = ShowDetailModel(
        showID: OfflineConstants.Watching.severance,
        user: AppUser.sample(),
        library: AppEnvironment(mode: .uiTest(.watching)).data.members.library(for: AppUser.sample().id),
        services: AppEnvironment(mode: .uiTest(.watching)).data.showDetail
    )
    ProviderPickerSheet(model: model)
    .task { await model.load() }
}
