import Foundation

/// Import Watch History's identifiers.
extension AccessibilityID {
    enum ImportHistory {
        static let open = "import.open"
        static let screen = "import.screen"
        static let chooseFile = "import.choose-file"
        static let photos = "import.photos"
        static let paste = "import.paste"
        static let scan = "import.scan"
        static let importOnDay = "import.import-on-day"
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

        /// The menu of other shows an unclear match could mean.
        static func check(_ id: Int) -> String {
            "import.check.\(id)"
        }

        /// Adds every aired episode of a show that was only named.
        static func addAll(_ id: Int) -> String {
            "import.add-all.\(id)"
        }
    }
}
