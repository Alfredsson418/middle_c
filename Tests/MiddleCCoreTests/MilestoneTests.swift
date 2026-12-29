import Foundation
import Testing
@testable import MiddleCCore

@Suite("Milestones")
struct MilestoneTests {
    private let day = PracticeDay(id: "2026-12-29")

    private func ids(_ book: StatsBook, lessons: Set<String> = [], path: PathProgress = PathProgress()) -> [String] {
        Milestone.new(.init(book: book, lessons: lessons, path: path)).map(\.id)
    }

    private func playing(_ items: [TuneItem], isCorrect: Bool = true) -> StatsBook {
        var book = StatsBook()
        for item in items { book.record(item, isCorrect: isCorrect, responseTime: .seconds(9), at: .now) }
        return book
    }

    private func mastered(_ keys: Set<String>) -> StatsBook {
        var book = StatsBook()
        for key in keys { for _ in 0..<8 { book.entries[key, default: NoteStats()].record(isCorrect: true, responseTime: .seconds(1), at: .now) } }
        return book
    }

    @Test("Each has its own id and words, and nothing is reached before you begin")
    func list() {
        #expect(Set(Milestone.all.map(\.id)).count == Milestone.all.count && Set(Milestone.all.map(\.title)).count == Milestone.all.count)
        #expect(Milestone.all.allSatisfy { !$0.detail.isEmpty && $0.symbol.isEmpty == ($0.letters != nil) })
        // Every level has some on each instrument.
        for instrument in Instrument.allCases { #expect(Set(Milestone.milestones(on: instrument).map(\.level)).count == Milestone.Level.allCases.count) }
        #expect(ids(StatsBook()).isEmpty)
        #expect(!Milestone.milestones(on: .drums).contains { $0.id == "firstTune" } && Milestone.milestones(on: .drums).contains { $0.id == "tenDays" })
    }

    @Test("Tunes: the first, with both hands, from every position")
    func tunes() {
        let mary = Tune.tune(id: "mary")!
        #expect(ids(playing([TuneItem(tune: mary, hand: .right)], isCorrect: false)).isEmpty)
        #expect(ids(playing([TuneItem(tune: mary, hand: .right)])) == ["firstTune"])
        #expect(ids(playing([TuneItem(tune: mary, hand: .both)])) == ["firstTune", "bothHands"])
        #expect(ids(playing([TuneItem(tune: mary, hand: .chords)])) == ["firstTune", "bothHands", "tuneWithChords"])
        let four = HandPosition.allCases.map { position in Tune.all.first { $0.position == position }! }
        #expect(ids(playing(four.map { TuneItem(tune: $0, hand: .left) })).contains("positions"))
        // The same tune in four ways is one tune.
        #expect(!ids(playing(Tune.all.prefix(7).flatMap { tune in TuneHands.allCases.map { TuneItem(tune: tune, hand: $0) } })).contains("eightTunes"))
        #expect(ids(playing(Tune.all.prefix(8).map { TuneItem(tune: $0, hand: .right) })).contains("eightTunes"))
    }

    @Test("What the statistics don't keep is noted when it happens")
    func events() {
        var book = StatsBook()
        book.milestoneEvents.insert(Milestone.Event.tuneWithBand.rawValue)
        #expect(ids(book) == ["tuneWithBand"])
    }

    @Test("Every note on a staff, a stage, lessons, and days with gaps between them")
    func others() {
        let bass = LearningPath.stage(id: "bassClef")!
        let all = mastered(bass.practice.statsKeys)
        #expect(ids(all) == ["bassNotes", "firstMastered", "masteringBass"])
        var most = all
        most.entries[bass.practice.statsKeys.first!] = nil
        #expect(ids(most) == ["firstMastered"])
        var path = PathProgress()
        path.update([bass], book: all)
        #expect(!ids(all, path: path).contains("firstStage"))
        #expect(ids(all, lessons: Set(bass.lessons), path: path) == ["firstLesson", "firstStage", "bassNotes", "firstMastered", "masteringBass"])
        // Saying you know a stage isn't playing it.
        var known = PathProgress()
        for stage in LearningPath.firstSteps.stages { known.setKnown(true, stage) }
        #expect(ids(StatsBook(), path: known).isEmpty)
        var days = StatsBook()
        for back in 0..<10 { days.history.record(mode: "noteID", isCorrect: nil, playedSeconds: 360, on: PracticeDay(id: "2026-0\(back % 9 + 1)-1\(back)")) }
        #expect(ids(days) == ["tenDays", "oneHour"])
    }

    @Test("Once reached it's kept, whatever happens to the statistics, and through saving")
    func kept() throws {
        var book = playing([TuneItem(tune: Tune.all[0], hand: .right)])
        #expect(book.milestones == nil)
        // What was there before milestones were kept has no date.
        book.keep(Milestone.new(.init(book: book)), on: nil)
        #expect(ids(book).isEmpty)
        book.keep(Milestone.new(.init(book: book, lessons: ["a"])), on: day)
        book.keep([Milestone.milestone(id: "firstLesson")!], on: PracticeDay(id: "2027-01-01"))
        book.entries = [:]
        let read = try JSONDecoder().decode(StatsBook.self, from: JSONEncoder().encode(book))
        #expect(read.milestones == ["firstTune": "", "firstLesson": "2026-12-29"] && read == book)
        let (reached, ahead) = read.milestones(on: .piano)
        #expect(reached.map(\.milestone.id) == ["firstLesson", "firstTune"] && reached.map(\.day) == [day, nil])
        #expect(ahead.first?.id == "tuneWithBand" && !ahead.contains { $0.instrument == .drums })
        #expect(try JSONDecoder().decode(StatsBook.self, from: Data("{}".utf8)).milestones == nil)
    }

    private func entry(_ key: String, correct: Int = 6, of attempts: Int? = nil, time: Double) -> (String, NoteStats) {
        var stats = NoteStats()
        stats.correct = correct
        stats.attempts = attempts ?? correct
        stats.averageResponseTime = time
        return (key, stats)
    }

    private func book(_ entries: [(String, NoteStats)]) -> StatsBook {
        var book = StatsBook()
        book.entries = Dictionary(uniqueKeysWithValues: entries)
        return book
    }

    @Test("Mastering takes every note of the staff, each with several right answers")
    func mastering() {
        let treble = LearningPath.stage(id: "trebleClef")!.practice.statsKeys.sorted(), mastering = Milestone.milestone(id: "masteringTreble")!
        #expect(ids(book(treble.map { entry($0, time: 1.4) })).contains("masteringTreble"))
        // Solid but slow is learnt, not mastered.
        let solid = ids(book(treble.map { entry($0, correct: 12, time: 4) }))
        #expect(solid.contains("trebleNotes") && !solid.contains("masteringTreble"))
        #expect(!ids(book(treble.map { entry($0, correct: 4, time: 1) })).contains("masteringTreble"))
        let some = book(treble.prefix(6).map { entry($0, time: 1.4) })
        #expect(mastering.count(in: some) == .init(done: 6, total: treble.count))
        #expect(Milestone.milestone(id: "firstTune")!.count(in: some) == nil)
        // Every one that's counted can be reached, and none is before you begin.
        for milestone in Milestone.all {
            guard let count = milestone.count(in: StatsBook()) else { continue }
            #expect(count.done == 0 && count.total > 0, "\(milestone.id)")
        }
    }

    @Test("Precision is a share of a day with enough answers")
    func precision() {
        func reached(_ right: Int, of all: Int) -> [String] {
            var book = StatsBook()
            for answer in 0..<all { book.history.record(mode: answer % 2 == 0 ? "noteID" : "chords", isCorrect: answer < right, seconds: 1, on: day) }
            return ids(book).filter { ["steadyAim", "precisionMaster", "notASlip"].contains($0) }
        }
        #expect(reached(18, of: 20) == ["steadyAim"] && reached(17, of: 20).isEmpty && reached(19, of: 19).isEmpty)
        #expect(reached(48, of: 50) == ["steadyAim", "precisionMaster"] && reached(47, of: 50) == ["steadyAim"])
        #expect(reached(25, of: 25) == ["steadyAim", "notASlip"])
    }

    @Test("Timing, speed, sprints and how much")
    func measured() {
        let figures = RhythmFigure.allCases.prefix(5).map(\.statsKey)
        #expect(ids(book(figures.map { entry($0, time: 0.03) })).contains("onTheBeat"))
        #expect(!ids(book(figures.map { entry($0, time: 0.031) })).contains("onTheBeat"))
        let hits = DrumPiece.allCases.prefix(3).map { entry(Groove.hitKey($0), time: 0.02) }
        // The drums of a groove are parts of it, not things of their own.
        #expect(ids(book(hits)) == ["tightDrummer"])
        let notes = LearningPath.stage(id: "grandStaff")!.practice.statsKeys.sorted().prefix(10)
        #expect(ids(book(notes.map { entry($0, correct: 5, of: 20, time: 1.5) })).contains("quickEyes"))
        var sprint = StatsBook()
        sprint.recordSprint(SprintResult(correct: 19, wrong: 0, date: .now), key: "a")
        #expect(ids(sprint).isEmpty)
        sprint.recordSprint(SprintResult(correct: 20, wrong: 3, date: .now), key: "b")
        #expect(ids(sprint) == ["sprinter"])
        var many = StatsBook()
        for _ in 0..<100 { many.history.record(mode: "noteID", isCorrect: false, seconds: 1, on: day) }
        #expect(ids(many) == ["hundredAnswers"])
    }

    @Test("What's shown as next has the counted one that's nearest")
    func next() {
        let treble = LearningPath.stage(id: "trebleClef")!.practice.statsKeys.sorted()
        #expect(StatsBook().nextMilestones(on: .piano, 3).map(\.id) == ["firstLesson", "firstTune", "tuneWithBand"])
        var some = book(treble.dropLast().map { entry($0, time: 2) })
        some.keep([Milestone.milestone(id: "firstMastered")!], on: nil)
        #expect(some.nextMilestones(on: .piano, 3).map(\.id) == ["firstLesson", "firstTune", "masteringTreble"])
    }
}
