import SwiftUI
import TVBoxDesignSystem
import TVBoxImport

/// The ways in: the camera first, for a poster or a list, then Photos, Files, and Paste.
struct ImportIntro: View {
    /// Why the last thing brought couldn't be used, if it couldn't.
    let problem: ImportError?
    let isIntelligent: Bool
    let onChooseFile: () -> Void
    let onRead: ([ImportInput]) -> Void
    let onScan: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.spacingLarge) {
                heading
                VStack(spacing: Metrics.spacingSmall) {
                    ScanImportTile(onScan: onScan)
                    LazyVGrid(columns: columns, spacing: Metrics.spacingSmall) {
                        PhotosImportTile(onRead: onRead)
                        tile("Files", systemImage: ImportViewConstants.Symbol.files, id: ImportID.chooseFile, action: onChooseFile)
                    }
                }
                PasteButton(supportedContentTypes: PastedItems.types) { providers in
                    Task { onRead(await PastedItems.inputs(from: providers)) }
                }
                .labelStyle(.titleAndIcon)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .accessibilityIdentifier(ImportID.paste)
                if let problem {
                    ErrorText(message: problem.message, alignment: .center)
                        .accessibilityIdentifier(ImportID.unreadable)
                }
                ImportFormatsNote(isIntelligent: isIntelligent)
            }
            .padding(.horizontal, Metrics.spacingLarge)
            .padding(.vertical, Metrics.spacingMedium)
            .frame(maxWidth: Metrics.formMaxWidth)
            .frame(maxWidth: .infinity)
        }
    }

    private typealias ImportID = AccessibilityID.ImportHistory

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: Metrics.spacingSmall), count: ImportViewConstants.tileColumns)
    }

    private var heading: some View {
        VStack(spacing: Metrics.spacingXSmall) {
            Image(systemName: ImportViewConstants.Symbol.hero)
                .font(.largeTitle)
                .imageScale(.large)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Palette.accent)
                .accessibilityHidden(true)
            Text("Add What You've Watched")
                .font(.title2.weight(.bold))
                .accessibilityAddTraits(.isHeader)
            Text("Snap a show's poster, or bring a screenshot or a list. TV Box finds the shows for you.")
                .foregroundStyle(Palette.secondaryText)
        }
        .multilineTextAlignment(.center)
        .padding(.top, Metrics.spacingMedium)
    }

    private func tile(_ title: LocalizedStringKey, systemImage: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ImportSourceTile(title: title, systemImage: systemImage)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }
}

/// One way in, as a large glass tile with its symbol over its name.
struct ImportSourceTile: View {
    let title: LocalizedStringKey
    let systemImage: String

    var body: some View {
        VStack(spacing: Metrics.spacingXSmall) {
            Image(systemName: systemImage)
                .font(.title2)
                .foregroundStyle(Palette.accent)
            Text(title)
                .font(.headline)
        }
        .frame(maxWidth: .infinity, minHeight: ImportViewConstants.tileMinimumHeight)
        .contentShape(.rect(cornerRadius: Metrics.cardCornerRadius))
        .adaptiveGlass(in: .rect(cornerRadius: Metrics.cardCornerRadius))
    }
}

/// What can be brought, and, where the device has it, that Apple Intelligence reads loose notes and screenshots.
private struct ImportFormatsNote: View {
    let isIntelligent: Bool

    var body: some View {
        note
            .font(.footnote)
            .foregroundStyle(Palette.secondaryText)
            .multilineTextAlignment(.center)
    }

    private var note: Text {
        guard isIntelligent else {
            return Text("Posters, screenshots, notes, spreadsheets, PDF, Word, and exports from Netflix, TV Time, and Trakt all work.")
        }
        return intelligentNote
    }

    private var intelligentNote: Text {
        Text("""
            Posters, screenshots, notes, spreadsheets, PDF, Word, and exports from Netflix, TV Time, and Trakt all work. \
            Apple Intelligence reads pictures and notes right on this device.
            """)
    }
}

#Preview {
    ImportIntro(problem: .noEpisodes, isIntelligent: true, onChooseFile: {}, onRead: { _ in }, onScan: {})
}
