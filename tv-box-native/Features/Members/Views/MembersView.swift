import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// Everyone in the group, A to Z with a section index, searchable by name, with follows a tap, swipe, or long-press away.
struct MembersView: View {
    let model: MembersModel
    let undo: UndoSlot
    @State private var query = ""

    var body: some View {
        content
            .navigationTitle("Members")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("Name or username"))
            .accessibilityIdentifier(AccessibilityID.Members.screen)
            .task { await model.load() }
            .alert("Couldn't Save", isPresented: saveErrorShown, presenting: model.saveError) { _ in
                Button("OK", role: .cancel) {}
            } message: { message in
                Text(message)
            }
            .undoToast(undo)
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .loaded:
            let sections = model.sections(matching: query)
            if sections.isEmpty {
                ContentUnavailableView.search(text: query)
            } else {
                list(sections)
            }
        case .failed:
            ContentUnavailableView {
                Label("Couldn't Load Members", systemImage: AppSymbols.warning)
            } description: {
                model.loadError.map { Text($0) } ?? Text("Check your connection and try again.")
            } actions: {
                Button("Try Again") { Task { await model.load() } }
                    .buttonStyle(.glass)
            }
        default:
            ProgressView()
                .controlSize(.large)
        }
    }

    private func list(_ sections: [MemberSection]) -> some View {
        List {
            ForEach(sections) { section in
                Section {
                    ForEach(section.members) { member in
                        MemberRow(member: member, model: model)
                    }
                } header: {
                    SectionTitle(Text(verbatim: section.letter))
                }
                .sectionIndexLabel(Text(verbatim: section.letter))
            }
        }
        .listSectionIndexVisibility(.visible)
        .refreshable { await model.refresh() }
    }

    private var saveErrorShown: Binding<Bool> {
        Binding(get: { model.saveError != nil }, set: { shown in if !shown { model.dismissSaveError() } })
    }
}
