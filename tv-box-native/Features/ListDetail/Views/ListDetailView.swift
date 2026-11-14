import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// A list like a playlist in Music: collage and name up top, a grid of shows below; its owner removes shows or deletes the list.
struct ListDetailView: View {
    let route: ListRoute
    let user: AppUser
    let data: DataServices
    @State private var model: ListDetailModel?
    @State private var confirmingDelete = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        content
            .navigationTitle(model?.list?.name ?? route.name)
            .navigationBarTitleDisplayMode(.inline)
            .accessibilityIdentifier(AccessibilityID.ListDetail.screen)
            .toolbar { toolbar }
            .task {
                if model == nil { model = data.members.listDetail(route, viewer: user.id) }
                await model?.load()
            }
            .confirmationDialog(
                Text("Delete \(model?.list?.name ?? route.name)?"),
                isPresented: $confirmingDelete,
                titleVisibility: .visible
            ) {
                Button("Delete List", role: .destructive) { delete() }
            } message: {
                Text("The list goes away for good. The shows stay in your library.")
            }
            .alert("Couldn't Save", isPresented: saveErrorShown, presenting: model?.saveError) { _ in
                Button("OK", role: .cancel) {}
            } message: { message in
                Text(message)
            }
    }

    @ViewBuilder private var content: some View {
        if let model, model.isMissing {
            ContentUnavailableView(
                "List Not Found",
                systemImage: ListDetailViewConstants.Symbol.missing,
                description: Text("This list may have been deleted.")
            )
        } else if let model, let list = model.list {
            grid(list, model: model)
        } else if let model, model.phase == .failed {
            ContentUnavailableView {
                Label("Couldn't Load This List", systemImage: AppSymbols.warning)
            } description: {
                model.loadError.map { Text($0) } ?? Text("Check your connection and try again.")
            } actions: {
                Button("Try Again") { Task { await model.load() } }
                    .buttonStyle(.glass)
                    .accessibilityIdentifier(AccessibilityID.ListDetail.retry)
            }
        } else {
            ProgressView()
                .controlSize(.large)
        }
    }

    private func grid(_ list: ShowList, model: ListDetailModel) -> some View {
        ScrollView {
            VStack(spacing: Metrics.spacingLarge) {
                ListHeader(list: list, owner: route.owner, items: model.items)
                if model.items.isEmpty {
                    ContentUnavailableView(
                        "No Shows Yet",
                        systemImage: ListDetailViewConstants.Symbol.empty,
                        description: model.isOwner
                            ? Text("Add shows to this list from each show's page.")
                            : Text("@\(route.owner.username) hasn't added any shows yet.")
                    )
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: ShowsViewConstants.gridMinimumWidth), spacing: Metrics.spacingSmall)]) {
                        ForEach(model.items) { item in
                            tile(item, model: model)
                        }
                    }
                    .motionSensitiveAnimation(.snappy, value: model.items.map(\.id))
                }
            }
            .padding(.horizontal, Metrics.spacingMedium)
            .padding(.bottom, Metrics.spacingLarge)
        }
    }

    private func tile(_ item: ShowListItem, model: ListDetailModel) -> some View {
        let source = ListDetailViewConstants.zoomPrefix + String(item.showID)
        return NavigationLink(value: PeopleRoute.show(ShowRoute(item, zoomSource: source))) {
            ListShowTile(item: item)
        }
        .buttonStyle(.plain)
        .zoomSource(source)
        .accessibilityIdentifier(AccessibilityID.ListDetail.show(item.showID))
        .contextMenu {
            if model.isOwner {
                Button("Remove from List", systemImage: ListDetailViewConstants.Symbol.remove, role: .destructive) {
                    Task { await model.remove(item) }
                }
            }
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            if let link = shareLink {
                ShareLink(item: link, subject: Text(model?.list?.name ?? route.name)) {
                    Label("Share List", systemImage: ListDetailViewConstants.Symbol.share)
                }
                .accessibilityIdentifier(AccessibilityID.ListDetail.share)
            }
            if model?.isOwner == true {
                Menu("More", systemImage: ListDetailViewConstants.Symbol.more) {
                    Button("Delete List", systemImage: ListDetailViewConstants.Symbol.delete, role: .destructive) {
                        confirmingDelete = true
                    }
                }
                .accessibilityIdentifier(AccessibilityID.ListDetail.more)
            }
        }
    }

    private var shareLink: URL? {
        URL(string: ProfileViewConstants.profileLinkBase + route.owner.username + ListDetailViewConstants.listsPath + route.id.uuidString)
    }

    /// Deletes the list and goes back to the owner's profile, which already shows its Lists.
    private func delete() {
        Task {
            if await model?.delete() == true { dismiss() }
        }
    }

    private var saveErrorShown: Binding<Bool> {
        Binding(get: { model?.saveError != nil }, set: { shown in if !shown { model?.dismissSaveError() } })
    }
}

/// The list's collage, name, owner, and size, centered like a playlist's header.
private struct ListHeader: View {
    let list: ShowList
    let owner: MemberRoute
    let items: [ShowListItem]

    var body: some View {
        VStack(spacing: Metrics.spacingSmall) {
            PosterCollage(paths: items.prefix(DataLimits.listCoverCount).map(\.showPosterPath), size: .w342)
                .frame(width: ListDetailViewConstants.collageWidth)
                .shadow(radius: ListDetailViewConstants.collageShadow)
            Text(list.name)
                .font(.title2.weight(.bold))
                .multilineTextAlignment(.center)
            Text("@\(owner.username) · ^[\(items.count) show](inflect: true)")
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
            if let description = list.description, !description.isEmpty {
                Text(description)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Metrics.spacingSmall)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// One show on a list: its poster with the name beneath.
private struct ListShowTile: View {
    let item: ShowListItem

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            PosterImage(path: item.showPosterPath)
            Text(item.showName)
                .font(.footnote.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    let environment = AppEnvironment(mode: .uiTest(.watching))
    let user = AppUser.sample()
    NavigationStack {
        ListDetailView(
            route: ListRoute(id: UUID(), owner: MemberRoute(id: user.id, username: user.username), name: "Weekend Binges"),
            user: user,
            data: environment.data
        )
    }
}
