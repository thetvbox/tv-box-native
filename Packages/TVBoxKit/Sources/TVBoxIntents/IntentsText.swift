import Foundation

/// Where the module's strings for Siri, Shortcuts, and widgets are found.
enum IntentsText {
    static let bundle = LocalizedStringResource.BundleDescription.atURL(Bundle.module.bundleURL)
}
