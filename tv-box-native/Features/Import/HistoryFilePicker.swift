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
                guard let urls = try? result.get() else { return }
                onPick(urls.map { .file(name: $0.lastPathComponent, data: Self.contents(of: $0)) })
            }
        }
    }

    /// A file from iCloud Drive or another app is lent for the read, then handed back.
    private static func contents(of url: URL) -> Data {
        let lent = url.startAccessingSecurityScopedResource()
        defer { if lent { url.stopAccessingSecurityScopedResource() } }
        return (try? Data(contentsOf: url)) ?? Data()
    }

    /// The bundled files a UI test names, such as `-uitest-import-file OfflineImportNotes.txt`, with commas between several.
    private static var uiTestFiles: [ImportInput]? {
        guard let names = UserDefaults.standard.string(forKey: OfflineConstants.ImportFile.key) else { return nil }
        return names.split(separator: ",").map(String.init).compactMap { name in
            Bundle.main.url(forResource: name, withExtension: nil).map { .file(name: name, data: contents(of: $0)) }
        }
    }
}
