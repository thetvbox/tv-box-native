import Foundation

/// The first sheet with anything in it from an Excel workbook, as rows of cell text in column order.
nonisolated enum SpreadsheetReader {
    static func rows(in archive: ZipArchive) -> [[String]]? {
        let shared = archive.contents(of: Office.sharedStrings).map(SharedStrings.read) ?? []
        let sheets = archive.paths.filter { $0.hasPrefix(Office.sheetFolder) && $0.hasSuffix(Office.xmlExtension) }
        for path in sheets.sorted(by: { $0.localizedStandardCompare($1) == .orderedAscending }) {
            guard let xml = archive.contents(of: path) else { continue }
            let rows = SheetCells.read(xml, shared: shared)
            if rows.contains(where: { $0.contains { !$0.isEmpty } }) { return rows }
        }
        return nil
    }
}

/// A Word document's paragraphs, one per line.
nonisolated enum WordReader {
    static func text(in archive: ZipArchive) -> String? {
        guard let xml = archive.contents(of: Office.wordDocument) else { return nil }
        let reader = OfficeText(textElement: Office.wordText, breakElement: Office.wordParagraph)
        return reader.read(xml)
    }
}

/// The strings an Excel workbook keeps once and cells point to by number.
private nonisolated enum SharedStrings {
    static func read(_ xml: Data) -> [String] {
        OfficeText(textElement: Office.sheetText, breakElement: Office.sharedItem).read(xml)
            .components(separatedBy: "\n").dropLast().map { $0 }
    }
}

/// Collects the text of one element and starts a new line after each of another, for Word paragraphs and Excel's strings.
private nonisolated final class OfficeText: NSObject, XMLParserDelegate {
    private let textElement: String
    private let breakElement: String
    private var output = ""
    private var inText = false

    init(textElement: String, breakElement: String) {
        self.textElement = textElement
        self.breakElement = breakElement
    }

    func read(_ xml: Data) -> String {
        let parser = XMLParser(data: xml)
        parser.delegate = self
        parser.parse()
        return output
    }

    func parser(
        _ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]
    ) {
        if name == textElement { inText = true }
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        if name == textElement { inText = false }
        if name == breakElement { output += "\n" }
    }

    // A line break inside one cell or paragraph would split it in two, so it becomes a space.
    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inText { output += string.replacingOccurrences(of: "\n", with: " ") }
    }
}

/// An Excel sheet's cells, placed by their column letters so empty cells keep the columns lined up.
private nonisolated final class SheetCells: NSObject, XMLParserDelegate {
    private let shared: [String]
    private var rows: [[String]] = []
    private var row: [Int: String] = [:]
    private var column = 0
    private var type = ""
    private var value = ""
    private var reading = false

    private init(shared: [String]) {
        self.shared = shared
    }

    static func read(_ xml: Data, shared: [String]) -> [[String]] {
        let cells = SheetCells(shared: shared)
        let parser = XMLParser(data: xml)
        parser.delegate = cells
        parser.parse()
        return cells.rows
    }

    func parser(
        _ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]
    ) {
        switch name {
        case Office.row: row = [:]
        case Office.cell:
            column = attributes[Office.reference].map(Self.column) ?? row.count
            type = attributes[Office.cellType] ?? ""
            value = ""
        case Office.cellValue, Office.sheetText: reading = true
        default: break
        }
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        switch name {
        case Office.cellValue, Office.sheetText: reading = false
        case Office.cell:
            let text = type == Office.sharedType ? Int(value).flatMap { shared.indices.contains($0) ? shared[$0] : nil } ?? "" : value
            row[column] = text.trimmingCharacters(in: .whitespacesAndNewlines)
        case Office.row:
            let width = (row.keys.max() ?? -1) + 1
            rows.append((0 ..< width).map { row[$0] ?? "" })
        default: break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if reading { value += string }
    }

    /// "C12" is the third column, counting from zero as 2.
    private static func column(_ reference: String) -> Int {
        reference.prefix { $0.isLetter }.uppercased().unicodeScalars.reduce(0) { total, letter in
            total * Office.alphabetLength + Int(letter.value - Office.letterA.value) + 1
        } - 1
    }
}

/// Where Excel and Word keep what TV Box reads, and the names of the elements in them.
private nonisolated enum Office {
    static let sharedStrings = "xl/sharedStrings.xml"
    static let sheetFolder = "xl/worksheets/sheet"
    static let xmlExtension = ".xml"
    static let wordDocument = "word/document.xml"
    static let wordText = "w:t"
    static let wordParagraph = "w:p"
    static let sheetText = "t"
    static let sharedItem = "si"
    static let row = "row"
    static let cell = "c"
    static let cellValue = "v"
    static let reference = "r"
    static let cellType = "t"
    static let sharedType = "s"
    static let alphabetLength = 26
    static let letterA: Unicode.Scalar = "A"
}
