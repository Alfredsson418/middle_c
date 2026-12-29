import Foundation
import Testing
@testable import MiddleCCore

@Suite("Reading in small steps")
struct SmallStepsTests {
    private var settings: PracticeSettings {
        var settings = PracticeSettings()
        settings.noteSet = .growing
        settings.bassRange.preset = .staffOnly
        settings.trebleRange.preset = .staffOnly
        return settings
    }

    private func learn(_ items: some Sequence<PracticeItem>, times: Int = 5, seconds: Double = 1.5, in book: inout StatsBook) {
        for item in items { for _ in 0..<times { book.record(item, isCorrect: true, responseTime: .seconds(seconds), at: .now) } }
    }

    private func names(_ settings: PracticeSettings, _ book: StatsBook) -> [String] { settings.asked(stats: book).map(\.pitch.id) }

    @Test("It starts with the clef's own line and its neighbours")
    func start() {
        var settings = settings
        #expect(names(settings, StatsBook()) == ["F3", "G3", "E3"])
        settings.clefSetting = .treble
        #expect(names(settings, StatsBook()) == ["G4", "A4", "F4"])
        settings.clefSetting = .grand
        #expect(names(settings, StatsBook()) == ["F3", "G4", "G3"])
    }

    @Test("One more each time all of them are learnt, until it's every note")
    func grows() {
        var book = StatsBook()
        for count in 3...9 {
            let asked = settings.asked(stats: book)
            #expect(asked.count == count)
            // All but one isn't enough.
            learn(asked.dropLast(), in: &book)
            #expect(settings.asked(stats: book).count == count)
            learn(asked.suffix(1), in: &book)
        }
        #expect(Set(settings.asked(stats: book)) == Set(settings.candidates()))
    }

    @Test("A few quick answers aren't enough, and neither are slow ones")
    func learnt() {
        var book = StatsBook()
        let notes = settings.asked(stats: book)
        learn(notes, times: 4, in: &book)
        #expect(settings.asked(stats: book).count == 3)
        var slow = StatsBook()
        slow.record(notes[0], isCorrect: false, responseTime: .seconds(5), at: .now)
        learn(notes, times: 5, seconds: 5, in: &slow)
        #expect(!SmallSteps.isLearnt(slow[notes[0]]))
    }

    @Test("When one slips, those already learnt stay and the newest waits")
    func slips() {
        var book = StatsBook()
        for _ in 3..<6 { learn(settings.asked(stats: book).filter { !SmallSteps.isLearnt(book[$0]) }, in: &book) }
        let before = settings.asked(stats: book)
        #expect(before.count == 6)
        for _ in 0..<6 { book.record(before[1], isCorrect: false, responseTime: .seconds(2), at: .now) }
        #expect(settings.asked(stats: book) == Array(before.dropLast()))
    }

    @Test("Sharps and flats come after the naturals, and a small pick is asked whole")
    func others() {
        var settings = settings
        settings.includeAccidentals = true
        let ladder = SmallSteps.ladder(settings.candidates())
        #expect(ladder.prefix(9).allSatisfy { $0.pitch.accidental == .natural } && ladder.count > 9 && ladder[9].pitch.accidental != .natural)
        #expect(SmallSteps.asked(of: Array(ladder.prefix(2)), stats: StatsBook()).count == 2)
        // Everything that will come up counts for goals.
        #expect(settings.candidates().count == ladder.count)
        settings.noteSet = .all
        #expect(settings.asked(stats: StatsBook()) == settings.candidates())
    }

    @Test("Names go from the staff first, then from the key, and come back after slips")
    func fading() {
        var settings = settings, book = StatsBook()
        let item = settings.candidates()[0]
        #expect(settings.nameHelp(for: item, stats: book) == .none)
        settings.namesFade = true
        #expect(settings.nameHelp(for: item, stats: book) == .staffAndKey)
        learn([item], times: 2, in: &book)
        #expect(settings.nameHelp(for: item, stats: book) == .key)
        learn([item], times: 3, in: &book)
        #expect(settings.nameHelp(for: item, stats: book) == .none)
        for _ in 0..<6 { book.record(item, isCorrect: false, responseTime: .seconds(2), at: .now) }
        #expect(settings.nameHelp(for: item, stats: book) == .key)
    }

    @Test("First Steps reads this way, and the setting survives saving")
    func path() throws {
        for id in ["bassClef", "trebleClef"] {
            let settings = LearningPath.stage(id: id)!.practice.settings(from: PracticeSettings())
            #expect(settings.noteSet == .growing && settings.namesFade)
        }
        let whole = LearningPath.stage(id: "grandStaff")!.practice.settings(from: settings)
        #expect(whole.noteSet == .all && !whole.namesFade)
        var saved = settings
        saved.namesFade = true
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: JSONEncoder().encode(saved)) == saved)
    }
}
