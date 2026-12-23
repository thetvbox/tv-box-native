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
        static let save = "import.save"
        static let done = "import.done"
        static let chooseAnother = "import.choose-another"
        static let unreadable = "import.unreadable"
        /// The page about the one show a picture or a name turned out to be.
        static let showcase = "import.showcase"
        static let showcaseTitle = "import.showcase-title"
        static let notThisShow = "import.not-this-show"
        static let allSeasons = "import.all-seasons"
        static let seasonsDone = "import.seasons-done"
        static let saveForLater = "import.save-for-later"
        static let addAnother = "import.add-another"
        static let addEvery = "import.add-every"
        static let addMore = "import.add-more"
        static let searchAgain = "import.search-again"
        /// Import from Search's bar.
        static let openFromSearch = "import.open-from-search"
        /// A show the file brings, by its TMDB id.
        static func show(_ id: Int) -> String {
            "import.show.\(id)"
        }

        /// The menu of other shows an unclear match could mean.
        static func check(_ id: Int) -> String {
            "import.check.\(id)"
        }

        /// How much of a show that was only named has been seen.
        static func add(_ id: Int) -> String {
            "import.add.\(id)"
        }

        /// A season's poster, by its number.
        static func season(_ number: Int) -> String {
            "import.season.\(number)"
        }

        /// Looks for a name TMDB had no show by.
        static func find(_ name: String) -> String {
            "import.find.\(name)"
        }

        /// A show found by hand.
        static func result(_ id: Int) -> String {
            "import.result.\(id)"
        }
    }
}
