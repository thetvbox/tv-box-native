import Foundation

/// Text in whichever encoding it was saved in, or nil when the bytes aren't text at all.
nonisolated enum TextDecoding {
    static func string(from data: Data) -> String? {
        if hasByteOrderMark(data) { return String(data: data, encoding: .utf16) }
        if let text = String(data: data, encoding: .utf8) { return looksLikeText(text) ? text : nil }
        guard let text = String(data: data, encoding: .windowsCP1252), looksLikeText(text) else { return nil }
        return text
    }

    /// UTF-16 text starts with a mark saying which way round its bytes go.
    private static func hasByteOrderMark(_ data: Data) -> Bool {
        guard data.count >= MemoryLayout<UInt16>.size else { return false }
        let mark = UInt16(littleEndian: data.withUnsafeBytes { $0.loadUnaligned(as: UInt16.self) })
        return ImportConstants.byteOrderMarks.contains(mark)
    }

    /// Binary files decode to text full of control characters; real text has almost none.
    private static func looksLikeText(_ text: String) -> Bool {
        let scalars = text.unicodeScalars.prefix(ImportConstants.sniffLength)
        let controls = scalars.count { $0.properties.generalCategory == .control && !"\n\r\t".unicodeScalars.contains($0) }
        return Double(controls) <= Double(scalars.count) * ImportConstants.controlShare
    }
}

/// Another app's JSON export: a list of records becomes a table with one column per field.
nonisolated enum JSONTable {
    static func rows(from data: Data) -> [[String]]? {
        guard let json = try? JSONSerialization.jsonObject(with: data) else { return nil }
        guard let records = list(in: json), !records.isEmpty else { return nil }
        var keys: [String] = []
        for record in records {
            for key in record.keys.sorted() where !keys.contains(key) { keys.append(key) }
        }
        return [keys] + records.map { record in keys.map { text(record[$0]) } }
    }

    /// The first list of objects, at the top or one level down, such as `{"history": [...]}`.
    private static func list(in json: Any) -> [[String: Any]]? {
        if let records = json as? [[String: Any]] { return records.map(flatten) }
        guard let object = json as? [String: Any] else { return nil }
        return object.keys.sorted().lazy.compactMap { object[$0] as? [[String: Any]] }.first.map { $0.map(flatten) }
    }

    /// Nested objects become dotted fields, such as `show.title`.
    private static func flatten(_ record: [String: Any]) -> [String: Any] {
        var flat: [String: Any] = [:]
        for (key, value) in record {
            guard let nested = value as? [String: Any] else {
                flat[key] = value
                continue
            }
            for (inner, innerValue) in flatten(nested) { flat["\(key).\(inner)"] = innerValue }
        }
        return flat
    }

    private static func text(_ value: Any?) -> String {
        switch value {
        case let string as String: string
        case let number as NSNumber: number.stringValue
        default: ""
        }
    }
}

/// A web page's words without its markup, one block per line.
nonisolated enum HTMLText {
    static func isHTML(_ text: String) -> Bool {
        let start = text.prefix(ImportConstants.sniffLength).lowercased()
        return ImportConstants.htmlMarkers.contains { start.contains($0) }
    }

    static func plain(_ html: String) -> String {
        html.replacing(/(?is)<(script|style)[^>]*>.*?<\/\1>/, with: "")
            .replacing(/(?i)<\/?(br|p|div|li|tr|h[1-6])[^>]*>/, with: "\n")
            .replacing(/(?i)<\/t[dh]>/, with: "\t")
            .replacing(/<[^>]+>/, with: "")
            .replacing("&amp;", with: "&").replacing("&nbsp;", with: " ").replacing("&quot;", with: "\"").replacing("&#39;", with: "'")
    }
}
