import SwiftUI
import TVBoxDesignSystem
import TVBoxImport

/// The ways in: Files, Photos, Paste, and Scan, under a line saying anything works, from TV Time's export to a handwritten list.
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
                LazyVGrid(columns: columns, spacing: Metrics.spacingSmall) {
                    tile("Files", systemImage: ImportViewConstants.Symbol.files, id: ImportID.chooseFile, action: onChooseFile)
                    PhotosImportTile(onRead: onRead)
                    ScanImportTile(onScan: onScan)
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
            Text("Bring Your History")
                .font(.title2.weight(.bold))
                .accessibilityAddTraits(.isHeader)
            Text("Choose anything that lists what you've watched. TV Box finds the shows and episodes for you.")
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
        let intelligence = isIntelligent
            ? Text(" Apple Intelligence reads loose notes and screenshots right on this device.") : Text(verbatim: "")
        Text("TV Time and Trakt exports, spreadsheets, CSV, PDF, Word, notes, screenshots, and photos of lists all work.\(intelligence)")
            .font(.footnote)
            .foregroundStyle(Palette.secondaryText)
            .multilineTextAlignment(.center)
    }
}

#Preview {
    ImportIntro(problem: .noEpisodes, isIntelligent: true, onChooseFile: {}, onRead: { _ in }, onScan: {})
}
