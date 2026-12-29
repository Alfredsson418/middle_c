import Foundation
import MiddleCCore
import Observation

/// The songs that come with the app, and the player's own: copies of the files they imported, in a folder of the app's own.
@MainActor
@Observable
final class SongLibrary {
    struct Item: Identifiable, Equatable {
        /// The file's name, which also names its best runs. An included song has a name that no file can have.
        let id: String
        /// Nil for an included song.
        let url: URL?
        let song: Song
    }

    /// The player's own.
    private(set) var items: [Item] = []

    /// What comes with the app, from easy to hard.
    static let included: [(level: IncludedSong.Level, items: [Item])] = IncludedSong.Level.allCases.map { level in
        (level, IncludedSong.all.filter { $0.level == level }.compactMap { included in
            (try? included.song()).map { Item(id: included.id, url: nil, song: $0) }
        })
    }

    private(set) var isLoading = false
    /// Files that couldn't be imported, and why.
    var problems: [String] = []

    @ObservationIgnored private let folder: URL?

    nonisolated static let fileExtensions = ["musicxml", "mxl", "xml"]

    init(bundleID: String) {
        folder = try? JSONStatsStore.defaultURL(bundleID: bundleID).deletingLastPathComponent().appending(component: "Songs")
    }

    func load() async {
        guard let folder, items.isEmpty, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        items = Self.sorted(await Self.read(folder))
    }

    /// Reading a long piece takes a moment, so not on the main thread.
    private nonisolated static func read(_ folder: URL) async -> [Item] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files.filter { fileExtensions.contains($0.pathExtension.lowercased()) }.compactMap { try? item($0) }
    }

    private nonisolated static func item(_ url: URL) throws -> Item {
        Item(id: url.lastPathComponent, url: url, song: try Song(data: Data(contentsOf: url), name: url.deletingPathExtension().lastPathComponent))
    }

    private static func sorted(_ items: [Item]) -> [Item] {
        items.sorted { $0.song.title.localizedStandardCompare($1.song.title) == .orderedAscending }
    }

    /// Copies files in, once they've proved readable. The originals stay where they are.
    func add(_ urls: [URL]) async {
        guard let folder else { return }
        for url in urls {
            do {
                let taken = Set(items.map(\.id))
                let new = try await Task.detached { try Self.copy(url, to: folder, taken: taken) }.value
                items = Self.sorted(items.filter { $0.id != new.id } + [new])
            } catch {
                problems.append("“\(url.lastPathComponent)”: \(error.localizedDescription)")
            }
        }
    }

    /// The same file again changes nothing; another one with the same name gets a number.
    private nonisolated static func copy(_ url: URL, to folder: URL, taken: Set<String>) throws -> Item {
        let data = try Data(contentsOf: url)
        let base = url.deletingPathExtension().lastPathComponent
        let song = try Song(data: data, name: base)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var name = url.lastPathComponent, number = 2
        while FileManager.default.fileExists(atPath: folder.appending(component: name).path) {
            if try Data(contentsOf: folder.appending(component: name)) == data { break }
            name = "\(base) \(number).\(url.pathExtension)"
            number += 1
        }
        let target = folder.appending(component: name)
        try data.write(to: target, options: .atomic)
        return Item(id: name, url: target, song: song)
    }

    /// To the Trash, so it can be put back.
    func remove(_ item: Item) {
        guard let url = item.url else { return }
        do {
            try FileManager.default.trashItem(at: url, resultingItemURL: nil)
            items.removeAll { $0.id == item.id }
        } catch {
            problems.append("“\(item.song.title)” couldn’t be moved to the Trash: \(error.localizedDescription)")
        }
    }
}
