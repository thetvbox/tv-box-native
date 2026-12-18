import Foundation

/// Rows of a comma-separated file read by their header's names, with quoted fields holding commas, quotes, and line breaks.
nonisolated struct CSVTable {
    let header: [String]
    let rows: [[String: String]]

    init(text: String) {
        var records = Self.records(in: text)
        header = records.isEmpty ? [] : records.removeFirst()
        let names = header
        rows = records.map { fields in
            Dictionary(zip(names, fields), uniquingKeysWith: { first, _ in first })
        }
    }

    /// Splits the text into records of fields; a quoted field keeps commas and line breaks, and two quotes inside it stand for one.
    private static func records(in text: String) -> [[String]] {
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
            case ",":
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
