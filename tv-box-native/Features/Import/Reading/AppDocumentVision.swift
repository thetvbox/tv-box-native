import CoreImage
import Foundation
import PDFKit
import QuickLookThumbnailing
import TVBoxImport
import UniformTypeIdentifiers
import Vision

/// The import's eyes: Vision reads pictures, PDFKit reads PDFs, and Quick Look draws any other file so Vision can read that too.
struct AppDocumentVision: DocumentVision {
    func text(inImage data: Data) async -> String {
        guard let image = CIImage(data: data, options: [.applyOrientationProperty: true]) else { return "" }
        return await Self.lines(in: image)
    }

    func text(inPDF data: Data) async -> String {
        guard let document = PDFDocument(data: data) else { return "" }
        if let text = document.string, text.contains(where: \.isLetter) { return text }
        var pages: [String] = []
        for index in 0 ..< min(document.pageCount, ImportViewConstants.Reading.pagesToRead) {
            guard let page = document.page(at: index) else { continue }
            let picture = page.thumbnail(of: ImportViewConstants.Reading.pageSize, for: .mediaBox)
            if let image = picture.cgImage { pages.append(await Self.lines(in: CIImage(cgImage: image))) }
        }
        return pages.joined(separator: "\n")
    }

    func text(previewing data: Data, named name: String) async -> String {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        let file = folder.appending(path: name.isEmpty ? ImportViewConstants.Reading.unnamedFile : name)
        defer { try? FileManager.default.removeItem(at: folder) }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: file)
            let request = QLThumbnailGenerator.Request(
                fileAt: file, size: ImportViewConstants.Reading.pageSize, scale: ImportViewConstants.Reading.previewScale,
                representationTypes: .thumbnail
            )
            let preview = try await QLThumbnailGenerator.shared.generateBestRepresentation(for: request)
            return await Self.lines(in: CIImage(cgImage: preview.cgImage))
        } catch {
            return ""
        }
    }

    /// The picture's words line by line, top to bottom; words far apart on a line become tab-separated cells, as in a table.
    private static func lines(in image: CIImage) async -> String {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        guard let observations = try? await request.perform(on: image) else { return "" }
        let words = observations.compactMap { observation -> TextBox? in
            guard let text = observation.topCandidates(1).first?.string else { return nil }
            return TextBox(text: text, frame: observation.boundingBox.cgRect)
        }
        return TextBox.rows(of: words).map { row in
            zip(row, row.dropFirst()).reduce(row.first?.text ?? "") { line, pair in
                let gap = pair.1.frame.minX - pair.0.frame.maxX
                return line + (gap > pair.0.frame.height * ImportViewConstants.Reading.cellGap ? "\t" : " ") + pair.1.text
            }
        }.joined(separator: "\n")
    }
}

/// A run of recognized text and where it sits, in Vision's coordinates where y grows upwards.
private struct TextBox {
    let text: String
    let frame: CGRect

    /// Boxes grouped into lines, top line first, each line left to right; boxes sharing most of their height share a line.
    static func rows(of boxes: [TextBox]) -> [[TextBox]] {
        var rows: [[TextBox]] = []
        for box in boxes.sorted(by: { $0.frame.midY > $1.frame.midY }) {
            let sameLine = rows.last?.last.map { last in
                abs(last.frame.midY - box.frame.midY) < last.frame.height * ImportViewConstants.Reading.sameLine
            }
            if sameLine == true {
                rows[rows.count - 1].append(box)
            } else {
                rows.append([box])
            }
        }
        return rows.map { $0.sorted { $0.frame.minX < $1.frame.minX } }
    }
}
