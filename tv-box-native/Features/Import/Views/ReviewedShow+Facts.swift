import SwiftUI
import TVBoxImport

extension ReviewedShow {
    /// The year it began and how many seasons it has, such as "2022 · 3 seasons".
    var facts: Text {
        let seasons = Text("^[\(seasons.count) season](inflect: true)")
        return year.map { Text("\(String($0)) · \(seasons)") } ?? seasons
    }
}
