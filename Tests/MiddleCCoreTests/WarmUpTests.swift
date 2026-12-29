import Foundation
import Testing
@testable import MiddleCCore

@Suite("Two-minute warm-up")
struct WarmUpTests {
    static let modes = ["noteID", "geography", "intervals", "chords", "keySignatures", "scales", "firstTunes"]

    private func book(_ keys: some Sequence<String>, correct: Int = 8, missed: Int = 0) -> StatsBook {
        var book = StatsBook()
        for key in keys {
            var stats = NoteStats()
            for _ in 0..<correct { stats.record(isCorrect: true, responseTime: .seconds(1), at: .now) }
            for _ in 0..<missed { stats.record(isCorrect: false, responseTime: .seconds(1), at: .now) }
            book.entries[key] = stats
        }
        return book
    }

    @Test("Two minutes of what's known, and only that")
    func plan() throws {
        var rng = SeededRandomNumberGenerator(seed: 8)
        let bass = LearningPath.stage(id: "bassClef")!.practice.statsKeys, white = LearningPath.stage(id: "keys")!.practice.statsKeys
        var both = book(bass.union(white))
        // Practised, but not known.
        both.entries.merge(book(["noteID:treble:G4", "chords:A-minor-symbol"], correct: 2, missed: 6).entries) { a, _ in a }
        let blocks = WarmUp.plan(modes: Self.modes, book: both, using: &rng)
        #expect(Set(blocks.map(\.mode)) == ["noteID", "geography"] && blocks.allSatisfy { $0.minutes == 1 })
        for block in blocks {
            let practice = try #require(WarmUp.practice(block))
            var odd = PracticeSettings()
            odd.noteSet = .custom
            odd.clefSetting = .treble
            odd.trebleRange.preset = .staffOnly
            let settings = practice.settings(from: odd)
            if block.mode == "noteID" {
                #expect(Set(settings.asked(stats: both).map(\.statsKey)) == block.items && block.items!.isSubset(of: bass))
            } else {
                #expect(Set(settings.asking(settings.geography.candidates()).map(\.statsKey)) == block.items && block.items!.isSubset(of: white))
            }
        }
        // A mode that's left out of the daily session stays out here too.
        let one = WarmUp.plan(modes: ["geography"], book: both, using: &rng)
        #expect(one.map(\.mode) == ["geography"] && one[0].minutes == 2)
    }

    @Test("Nothing until enough is known, and never more than the best known ones")
    func amount() {
        var rng = SeededRandomNumberGenerator(seed: 8)
        #expect(WarmUp.plan(modes: Self.modes, book: StatsBook(), using: &rng).isEmpty)
        #expect(WarmUp.plan(modes: Self.modes, book: book(["noteID:bass:F3", "noteID:bass:G3", "noteID:bass:A3"]), using: &rng).isEmpty)
        let all = Set(PathPractice.notes("", on: .grand, range: .twoLedgerLines).statsKeys)
        #expect(all.count > WarmUp.most)
        #expect(WarmUp.known(in: book(all), modes: Self.modes)["noteID"]?.count == WarmUp.most)
    }

    @Test("What may be asked isn't saved with the settings, and an ordinary block has none")
    func storage() throws {
        var settings = PracticeSettings()
        settings.onlyItems = ["noteID:bass:F3"]
        #expect(settings.candidates().map(\.statsKey) == ["noteID:bass:F3"])
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: JSONEncoder().encode(settings)).onlyItems == nil)
        #expect(WarmUp.practice(DailyBlock(mode: "noteID", minutes: 3)) == nil)
        #expect(try JSONDecoder().decode(DailyBlock.self, from: Data(#"{"mode": "noteID", "minutes": 3}"#.utf8)) == DailyBlock(mode: "noteID", minutes: 3))
    }
}
