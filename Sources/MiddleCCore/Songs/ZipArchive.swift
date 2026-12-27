import Compression
import Foundation

/// Reads files out of a zip archive, as compressed MusicXML (`.mxl`) is one. Only what those need: stored and deflated files.
struct ZipArchive {
    struct Entry {
        let name: String
        fileprivate let method: Int, compressedSize: Int, size: Int, offset: Int
    }

    /// More than any score needs. Guards against files that unpack to something enormous.
    static let maxSize = 50_000_000

    let entries: [Entry]
    private let bytes: [UInt8]

    /// Nil if it isn't a zip archive.
    init?(_ data: Data) {
        let bytes = [UInt8](data)
        // The directory is at the end, found through a record with this signature, after which only a comment can follow.
        guard bytes.count >= 22,
              let end = stride(from: bytes.count - 22, through: max(0, bytes.count - 22 - 65_535), by: -1)
                  .first(where: { Self.number(bytes, $0, 4) == 0x0605_4b50 }),
              let count = Self.number(bytes, end + 10, 2), var at = Self.number(bytes, end + 16, 4) else { return nil }
        var entries: [Entry] = []
        for _ in 0..<count {
            guard Self.number(bytes, at, 4) == 0x0201_4b50, let method = Self.number(bytes, at + 10, 2),
                  let compressed = Self.number(bytes, at + 20, 4), let size = Self.number(bytes, at + 24, 4),
                  let nameLength = Self.number(bytes, at + 28, 2), let extra = Self.number(bytes, at + 30, 2),
                  let comment = Self.number(bytes, at + 32, 2), let offset = Self.number(bytes, at + 42, 4),
                  at + 46 + nameLength <= bytes.count else { return nil }
            entries.append(Entry(name: String(decoding: bytes[(at + 46)..<(at + 46 + nameLength)], as: UTF8.self), method: method,
                                 compressedSize: compressed, size: size, offset: offset))
            at += 46 + nameLength + extra + comment
        }
        self.bytes = bytes
        self.entries = entries
    }

    func contents(of entry: Entry) -> Data? {
        guard Self.number(bytes, entry.offset, 4) == 0x0403_4b50, let name = Self.number(bytes, entry.offset + 26, 2),
              let extra = Self.number(bytes, entry.offset + 28, 2) else { return nil }
        let start = entry.offset + 30 + name + extra
        guard start + entry.compressedSize <= bytes.count, entry.size <= Self.maxSize else { return nil }
        let packed = bytes[start..<(start + entry.compressedSize)]
        switch entry.method {
        case 0: return Data(packed)
        case 8:
            guard entry.size > 0 else { return Data() }
            var unpacked = [UInt8](repeating: 0, count: entry.size)
            let written = packed.withUnsafeBufferPointer { source in
                source.isEmpty ? 0 : compression_decode_buffer(&unpacked, entry.size, source.baseAddress!, source.count, nil, COMPRESSION_ZLIB)
            }
            return written == entry.size ? Data(unpacked) : nil
        default: return nil
        }
    }

    /// Little-endian; nil past the end.
    private static func number(_ bytes: [UInt8], _ at: Int, _ count: Int) -> Int? {
        guard at >= 0, at <= bytes.count - count else { return nil }
        return (0..<count).reduce(0) { $0 | Int(bytes[at + $1]) << (8 * $1) }
    }
}
