import SwiftUI

extension View {
    /// The Files picker for another tracker's export, handing back what the chosen file holds, or nothing it could read.
    func historyFilePicker(isPresented: Binding<Bool>, onPick: @escaping (Data) -> Void) -> some View {
        modifier(HistoryFilePicker(isPresented: isPresented, onPick: onPick))
    }
}

/// iOS's own Files sheet; UI tests, which can't answer it, are handed a bundled export the moment it would open.
private struct HistoryFilePicker: ViewModifier {
    @Binding var isPresented: Bool
    let onPick: (Data) -> Void

    func body(content: Content) -> some View {
        if let sample = Self.uiTestFile {
            content.onChange(of: isPresented) { _, presented in
                guard presented else { return }
                isPresented = false
                onPick(sample)
            }
        } else {
            content.fileImporter(isPresented: $isPresented, allowedContentTypes: ImportViewConstants.fileTypes) { result in
                guard let url = try? result.get() else { return }
                onPick(Self.contents(of: url))
            }
        }
    }

    /// A file from iCloud Drive or another app is lent for the read, then handed back.
    private static func contents(of url: URL) -> Data {
        let lent = url.startAccessingSecurityScopedResource()
        defer { if lent { url.stopAccessingSecurityScopedResource() } }
        return (try? Data(contentsOf: url)) ?? Data()
    }

    private static var uiTestFile: Data? {
        typealias File = OfflineConstants.ImportFile
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains(File.unreadableArgument) { return Data(File.unreadable.utf8) }
        guard arguments.contains(File.argument), let url = Bundle.main.url(forResource: File.name, withExtension: File.fileExtension) else {
            return nil
        }
        return try? Data(contentsOf: url)
    }
}
