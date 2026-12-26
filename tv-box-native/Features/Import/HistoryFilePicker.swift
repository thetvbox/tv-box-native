import SwiftUI
import TVBoxImport

extension View {
    /// The Files picker for anything to import, several files at once, handing back what each holds.
    func historyFilePicker(isPresented: Binding<Bool>, onPick: @escaping ([ImportInput]) -> Void) -> some View {
        modifier(HistoryFilePicker(isPresented: isPresented, onPick: onPick))
    }
}

/// iOS's own Files sheet; UI tests, which can't answer it, are handed a bundled file the moment it would open.
private struct HistoryFilePicker: ViewModifier {
    @Binding var isPresented: Bool
    let onPick: ([ImportInput]) -> Void

    func body(content: Content) -> some View {
        if let samples = Self.uiTestFiles {
            content.onChange(of: isPresented) { _, presented in
                guard presented else { return }
                isPresented = false
                onPick(samples)
            }
        } else {
            content.fileImporter(
                isPresented: $isPresented, allowedContentTypes: ImportViewConstants.fileTypes, allowsMultipleSelection: true
            ) { result in
                // Files that can't be opened are read as nothing, which says so.
                Task { onPick(await BroughtFiles.read((try? result.get()) ?? [])) }
            }
        }
    }

    /// The bundled files a UI test names, such as `-uitest-import-file OfflineImportNotes.txt`, with commas between several.
    private static var uiTestFiles: [ImportInput]? {
        guard let names = UserDefaults.standard.string(forKey: OfflineConstants.ImportFile.key) else { return nil }
        return names.split(separator: ",").map(String.init).compactMap { name in
            Bundle.main.url(forResource: name, withExtension: nil).map { .file(name: name, data: BroughtFiles.contents(of: $0)) }
        }
    }
}
