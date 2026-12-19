import Foundation

/// Rows of a separated-values file by their header's names; quoted fields hold separators, quotes, and line breaks.
nonisolated struct CSVTable {
    let header: [String]
    let rows: [[String: String]]
    /// Every record as read, the header first.
    let records: [[String]]

    init(text: String, separator: Character = ",") {
        let all = Self.records(in: text, separator: separator)
        records = all
        header = all.first ?? []
        let names = header
        rows = all.dropFirst().map { fields in
            Dictionary(zip(names, fields), uniquingKeysWith: { first, _ in first })
        }
    }

    /// Splits the text into records of fields; a quoted field keeps commas and line breaks, and two quotes inside it stand for one.
    private static func records(in text: String, separator: Character) -> [[String]] {
        var records: [[String]] = []
        var record: [String] = []
        var field = ""
        var quoted = false
        let characters = Array(text)
        var index = 0
        while index < characters.count {
            let character = characters[index]
            index += 1
            if quoted {
                guard character == "\"" else { field.append(character); continue }
                if index < characters.count, characters[index] == "\"" {
                    field.append(character)
                    index += 1
                } else {
                    quoted = false
                }
                continue
            }
            switch character {
            case "\"" where field.isEmpty:
                quoted = true
            case separator:
                record.append(field)
                field = ""
            case "\n", "\r\n", "\r":
                record.append(field)
                if record != [""] { records.append(record) }
                record = []
                field = ""
            default:
                field.append(character)
            }
        }
        record.append(field)
        if record != [""] { records.append(record) }
        return records
    }
}
