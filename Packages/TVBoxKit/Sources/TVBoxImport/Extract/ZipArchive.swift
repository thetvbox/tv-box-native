import Compression
import Foundation

/// The files inside a .zip, such as an Excel or Word document or a tracker's export, read with Apple's own inflater.
nonisolated struct ZipArchive {
    private let data: Data
    private let entries: [String: Entry]

    /// Nil when the data isn't a zip or its directory can't be read.
    init?(_ data: Data) {
        guard data.count >= Zip.localHeaderSize, data.uint32(at: 0) == Zip.localHeaderMagic, let entries = Self.directory(of: data) else {
            return nil
        }
        self.data = data
        self.entries = entries
    }

    /// Every file's path inside the archive, in name order, without the hidden twins Finder adds.
    var paths: [String] {
        entries.keys.filter { !$0.hasPrefix(Zip.finderFolder) }.sorted()
    }

    /// A file's contents, inflated, or nil when it isn't there or can't be read.
    func contents(of path: String) -> Data? {
        guard let entry = entries[path] else { return nil }
        let header = entry.headerOffset
        guard header + Zip.localHeaderSize <= data.count, data.uint32(at: header) == Zip.localHeaderMagic else { return nil }
        let start = header + Zip.localHeaderSize + Int(data.uint16(at: header + Zip.nameLengthOffset))
            + Int(data.uint16(at: header + Zip.extraLengthOffset))
        guard start + entry.compressedSize <= data.count else { return nil }
        let stored = data.subdata(in: start ..< start + entry.compressedSize)
        switch entry.method {
        case Zip.stored: return stored
        case Zip.deflated: return Self.inflate(stored, size: entry.size)
        default: return nil
        }
    }

    private struct Entry {
        let method: UInt16
        let compressedSize: Int
        let size: Int
        let headerOffset: Int
    }

    /// Reads the central directory the end record points to.
    private static func directory(of data: Data) -> [String: Entry]? {
        guard let end = endRecord(in: data) else { return nil }
        var offset = Int(data.uint32(at: end + Zip.directoryOffsetField))
        let count = Int(data.uint16(at: end + Zip.entryCountField))
        var entries: [String: Entry] = [:]
        for _ in 0 ..< count {
            guard offset + Zip.directoryHeaderSize <= data.count, data.uint32(at: offset) == Zip.directoryMagic else { return nil }
            let nameLength = Int(data.uint16(at: offset + Zip.directoryNameLength))
            let skip = nameLength + Int(data.uint16(at: offset + Zip.directoryExtraLength))
                + Int(data.uint16(at: offset + Zip.directoryCommentLength))
            let nameStart = offset + Zip.directoryHeaderSize
            guard nameStart + nameLength <= data.count else { return nil }
            let name = String(bytes: data.subdata(in: nameStart ..< nameStart + nameLength), encoding: .utf8) ?? ""
            entries[name] = Entry(
                method: data.uint16(at: offset + Zip.directoryMethod),
                compressedSize: Int(data.uint32(at: offset + Zip.directoryCompressedSize)),
                size: Int(data.uint32(at: offset + Zip.directorySize)),
                headerOffset: Int(data.uint32(at: offset + Zip.directoryHeaderOffset))
            )
            offset = nameStart + skip
        }
        return entries
    }

    /// The end-of-directory record, searched for backwards past any archive comment.
    private static func endRecord(in data: Data) -> Int? {
        guard data.count >= Zip.endRecordSize else { return nil }
        let earliest = max(0, data.count - Zip.endRecordSize - Int(UInt16.max))
        var offset = data.count - Zip.endRecordSize
        while offset >= earliest {
            if data.uint32(at: offset) == Zip.endMagic { return offset }
            offset -= 1
        }
        return nil
    }

    /// Raw DEFLATE, which Compression's zlib algorithm reads without a header.
    private static func inflate(_ compressed: Data, size: Int) -> Data? {
        guard size > 0 else { return Data() }
        guard size <= compressed.count * Zip.mostExpansion else { return nil }
        let source = [UInt8](compressed)
        var output = [UInt8](repeating: 0, count: size)
        let written = compression_decode_buffer(&output, size, source, source.count, nil, COMPRESSION_ZLIB)
        return written == size ? Data(output) : nil
    }
}

/// Where a zip keeps each number, by the format's own layout.
private nonisolated enum Zip {
    static let localHeaderMagic: UInt32 = 0x0403_4B50
    static let directoryMagic: UInt32 = 0x0201_4B50
    static let endMagic: UInt32 = 0x0605_4B50
    static let localHeaderSize = 30
    static let nameLengthOffset = 26
    static let extraLengthOffset = 28
    static let directoryHeaderSize = 46
    static let directoryMethod = 10
    static let directoryCompressedSize = 20
    static let directorySize = 24
    static let directoryNameLength = 28
    static let directoryExtraLength = 30
    static let directoryCommentLength = 32
    static let directoryHeaderOffset = 42
    static let endRecordSize = 22
    static let entryCountField = 10
    static let directoryOffsetField = 16
    static let stored: UInt16 = 0
    static let deflated: UInt16 = 8
    /// DEFLATE can't grow data further than this, so a bigger claim is a damaged or hostile file.
    static let mostExpansion = 1_032
    static let finderFolder = "__MACOSX/"
}

private nonisolated extension Data {
    /// A little-endian number at a byte offset, as zip stores every number.
    func uint16(at offset: Int) -> UInt16 {
        UInt16(littleEndian: withUnsafeBytes { $0.loadUnaligned(fromByteOffset: offset, as: UInt16.self) })
    }

    func uint32(at offset: Int) -> UInt32 {
        UInt32(littleEndian: withUnsafeBytes { $0.loadUnaligned(fromByteOffset: offset, as: UInt32.self) })
    }
}
