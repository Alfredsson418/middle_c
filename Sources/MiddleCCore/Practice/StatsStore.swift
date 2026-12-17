import Foundation

/// Persists the stats as Codable JSON, written atomically.
///
/// JSON rather than SwiftData: the data is one small dictionary (a few hundred entries) with no queries or
/// relationships, so a JSON file is simpler, easy to inspect and back up, and testable without a model
/// container.
public struct JSONStatsStore: Sendable {
    public enum LoadError: Error, Equatable {
        /// The file exists but couldn't be decoded; it was moved to `backupURL`.
        case corrupt(backupURL: URL)
    }

    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    /// `~/Library/Application Support/<bundleID>/stats.json`
    public static func defaultURL(bundleID: String) throws -> URL {
        let support = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                  appropriateFor: nil, create: true)
        return support.appending(components: bundleID, "stats.json")
    }

    /// Loads the book; an empty one if there's no file yet. A corrupt file is moved aside, never overwritten,
    /// so nothing is lost silently.
    public func load() throws -> StatsBook {
        guard FileManager.default.fileExists(atPath: url.path) else { return StatsBook() }
        let data = try Data(contentsOf: url)
        do {
            return try JSONDecoder.stats.decode(StatsBook.self, from: data)
        } catch {
            let stamp = Int(Date().timeIntervalSince1970)
            let backup = url.deletingPathExtension().appendingPathExtension("corrupt-\(stamp).json")
            try FileManager.default.moveItem(at: url, to: backup)
            throw LoadError.corrupt(backupURL: backup)
        }
    }

    public func save(_ book: StatsBook) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder.stats.encode(book).write(to: url, options: .atomic)
    }
}

extension JSONEncoder {
    static var stats: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]  // readable, diffable
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

extension JSONDecoder {
    static var stats: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
