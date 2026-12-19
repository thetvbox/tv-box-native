import UIKit

/// What a UI test's Paste finds: a copied line of notes and a copied screenshot.
enum OfflineImportSamples {
    static func copyToPasteboard() {
        let screenshot = Bundle.main.url(forResource: OfflineConstants.ImportFile.screenshot, withExtension: nil)
            .flatMap { try? Data(contentsOf: $0) }.flatMap(UIImage.init(data:))
        var items: [[String: Any]] = [[UIPasteboard.typeAutomatic: OfflineConstants.ImportFile.pastedText]]
        if let screenshot { items.append([UIPasteboard.typeAutomatic: screenshot]) }
        UIPasteboard.general.setItems(items)
    }
}
