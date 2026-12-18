import Foundation

/// Import Watch History's identifiers.
extension AccessibilityID {
    enum ImportHistory {
        static let open = "import.open"
        static let screen = "import.screen"
        static let chooseFile = "import.choose-file"
        static let progress = "import.progress"
        static let summary = "import.summary"
        static let notFound = "import.not-found"
        static let save = "import.save"
        static let done = "import.done"
        static let chooseAnother = "import.choose-another"
        static let unreadable = "import.unreadable"
        /// A show the file brings, by its TMDB id.
        static func show(_ id: Int) -> String {
            "import.show.\(id)"
        }
    }
}
