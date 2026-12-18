import Foundation
import Testing
@testable import MiddleCCore

private func item(_ pitch: String, _ clef: Clef = .bass) -> PracticeItem {
    PracticeItem(pitch: SpelledPitch(pitch)!, clef: clef)
}

/// A book where each item has `attempts` tries, `correct` right, and an average time.
private func book(_ rows: [(PracticeItem, attempts: Int, correct: Int, seconds: Double?)]) -> StatsBook {
    var book = StatsBook()
    for (item, attempts, correct, seconds) in rows {
        var stats = NoteStats()
        stats.attempts = attempts
        stats.correct = correct
        stats.averageResponseTime = seconds
        book.entries[item.statsKey] = stats
    }
    return book
}

@Suite("Note stats")
struct NoteStatsTests {
    let date = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("Counts attempts and correct answers, stamps last seen")
    func counting() {
        var stats = NoteStats()
        stats.record(isCorrect: true, responseTime: .seconds(1), at: date)
        stats.record(isCorrect: false, responseTime: .seconds(1), at: date + 5)
        #expect(stats.attempts == 2)
        #expect(stats.correct == 1)
        #expect(stats.accuracy == 0.5)
        #expect(stats.lastSeen == date + 5)
    }

    @Test("EWMA: first sample sets it, later samples move it 30% of the way")
    func ewma() {
        var stats = NoteStats()
        stats.record(isCorrect: true, responseTime: .seconds(2), at: date)
        #expect(stats.averageResponseTime == 2)
        stats.record(isCorrect: true, responseTime: .seconds(1), at: date)
        #expect(abs(stats.averageResponseTime! - 1.7) < 1e-9)
    }

    @Test("Wrong answers don't affect the time average; long samples are capped")
    func ewmaEdgeCases() {
        var stats = NoteStats()
        stats.record(isCorrect: false, responseTime: .seconds(1), at: date)
        #expect(stats.averageResponseTime == nil)
        stats.record(isCorrect: true, responseTime: .seconds(60), at: date)
        #expect(stats.averageResponseTime == NoteStats.maxResponseTime)
    }

    @Test("Smoothed accuracy: unseen is 50%, never reaches 0 or 1")
    func smoothing() {
        #expect(NoteStats().smoothedAccuracy == 0.5)
        var perfect = NoteStats()
        perfect.attempts = 3
        perfect.correct = 3
        #expect(perfect.smoothedAccuracy == 0.8)
    }

    @Test func durationSeconds() {
        #expect(Duration.milliseconds(1500).seconds == 1.5)
    }
}

@Suite("Stats persistence")
struct StatsStoreTests {
    let directory = FileManager.default.temporaryDirectory.appending(path: "middlec-tests-\(UUID().uuidString)")
    var url: URL { directory.appending(path: "stats.json") }

    @Test("Missing file loads as an empty book")
    func missingFile() throws {
        #expect(try JSONStatsStore(url: url).load() == StatsBook())
    }

    @Test("Round-trips through the file, creating the directory")
    func roundTrip() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        var original = StatsBook()
        original.record(item("C3"), isCorrect: true, responseTime: .milliseconds(1200), at: Date(timeIntervalSince1970: 1_800_000_000))
        original.record(item("F#5", .treble), isCorrect: false, responseTime: .seconds(3), at: Date(timeIntervalSince1970: 1_800_000_100))
        let store = JSONStatsStore(url: url)
        try store.save(original)
        #expect(try store.load() == original)
    }

    @Test("A corrupt file is moved aside, not overwritten")
    func corruptFile() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: url)
        #expect {
            try JSONStatsStore(url: url).load()
        } throws: { error in
            guard case JSONStatsStore.LoadError.corrupt(let backup) = error else { return false }
            return (try? String(contentsOf: backup, encoding: .utf8)) == "not json"
        }
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test("Stats are keyed by clef and spelling")
    func keys() {
        var book = StatsBook()
        let now = Date()
        book.record(item("C4", .treble), isCorrect: true, responseTime: .seconds(1), at: now)
        book.record(item("C4", .bass), isCorrect: false, responseTime: .seconds(1), at: now)
        book.record(item("C#4", .treble), isCorrect: false, responseTime: .seconds(1), at: now)
        #expect(book.entries.count == 3)
        #expect(book[item("Db4", .treble)] == nil)
    }
}

@Suite("Weighted selection")
struct WeightedSelectorTests {
    let selector = WeightedSelector()
    let weak = item("C3"), strong = item("D3"), slow = item("E3"), unseen = item("F3")

    @Test("Lower accuracy means higher weight; every weight is at least the floor")
    func accuracyOrdering() {
        let stats = book([(weak, 10, 3, 1.0), (strong, 10, 10, 1.0)])
        let w = selector.weights(for: [weak, strong, unseen], stats: stats, excluding: nil)
        #expect(w[0] > w[2])  // weak > unseen (50%)
        #expect(w[2] > w[1])  // unseen > strong
        #expect(w.allSatisfy { $0 >= selector.floor })
    }

    @Test("Slower than the median adds weight; at or below the median adds none")
    func speed() {
        // Same accuracy; times 1, 1, 2 s → median 1 s. The 2 s note is at slowRatio, so it gets the full speed weight.
        let stats = book([(weak, 10, 10, 1.0), (strong, 10, 10, 1.0), (slow, 10, 10, 2.0)])
        let w = selector.weights(for: [weak, strong, slow], stats: stats, excluding: nil)
        #expect(w[0] == w[1])
        #expect(abs((w[2] - w[0]) - selector.speedWeight) < 1e-9)
    }

    @Test("The previous item has weight 0, unless it's the only candidate")
    func excludesPrevious() {
        let w = selector.weights(for: [weak, strong], stats: StatsBook(), excluding: weak)
        #expect(w[0] == 0)
        #expect(selector.weights(for: [weak], stats: StatsBook(), excluding: weak) == [selector.weights(for: [weak], stats: StatsBook(), excluding: nil)[0]])
    }

    @Test("Seeded run: never repeats, every note appears, weak notes come up more")
    func distribution() {
        var rng = SeededRandomNumberGenerator(seed: 2026)
        let candidates = [weak, strong, slow, unseen]
        let stats = book([(weak, 20, 4, 3.0), (strong, 20, 20, 1.0), (slow, 20, 20, 2.5)])
        var counts: [PracticeItem: Int] = [:]
        var previous: PracticeItem?
        for _ in 0..<4000 {
            let next = selector.select(from: candidates, stats: stats, excluding: previous, using: &rng)!
            #expect(next != previous)
            counts[next, default: 0] += 1
            previous = next
        }
        #expect(candidates.allSatisfy { counts[$0, default: 0] > 0 })
        #expect(counts[weak]! > counts[unseen]!)
        #expect(counts[unseen]! > counts[strong]!)
        #expect(counts[slow]! > counts[strong]!)
    }

    @Test("Same seed, same sequence")
    func deterministic() {
        let candidates = [weak, strong, slow, unseen]
        func run() -> [PracticeItem] {
            var rng = SeededRandomNumberGenerator(seed: 99)
            var previous: PracticeItem?
            return (0..<50).map { _ in
                let next = selector.select(from: candidates, stats: StatsBook(), excluding: previous, using: &rng)!
                previous = next
                return next
            }
        }
        #expect(run() == run())
    }

    @Test func emptyCandidates() {
        var rng = SeededRandomNumberGenerator(seed: 1)
        #expect(selector.select(from: [PracticeItem](), stats: StatsBook(), excluding: nil, using: &rng) == nil)
    }
}

@Suite("Stats file version 2")
struct StatsMigrationTests {
    @Test("Version 1 Note Identification keys gain the noteID prefix; other modes' keys are kept")
    func migrate() throws {
        let json = #"{"version":1,"entries":{"treble:C4":{"attempts":1,"correct":1},"geography:F#":{"attempts":3,"correct":2}}}"#
        let book = try JSONDecoder().decode(StatsBook.self, from: Data(json.utf8))
        #expect(Set(book.entries.keys) == ["noteID:treble:C4", "geography:F#"])
        #expect(book[PracticeItem(pitch: .middleC, clef: .treble)]?.attempts == 1)
    }

    @Test("Version 2 files load unchanged and aren't marked as migrated")
    func current() throws {
        var book = StatsBook()
        book.record(PracticeItem(pitch: .middleC, clef: .bass), isCorrect: true, responseTime: .seconds(1), at: Date())
        let decoded = try JSONDecoder().decode(StatsBook.self, from: JSONEncoder().encode(book))
        #expect(decoded == book)
        #expect(decoded.migratedFromVersion == nil)
        #expect(decoded.entries.keys.first == "noteID:bass:C4")
    }
}
