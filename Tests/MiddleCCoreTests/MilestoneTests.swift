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
        #expect(Milestone.all.allSatisfy { !$0.detail.isEmpty && !$0.symbol.isEmpty })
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
        #expect(ids(all) == ["bassNotes"])
        var most = all
        most.entries[bass.practice.statsKeys.first!] = nil
        #expect(ids(most).isEmpty)
        var path = PathProgress()
        path.update([bass], book: all)
        #expect(!ids(all, path: path).contains("firstStage"))
        #expect(ids(all, lessons: Set(bass.lessons), path: path) == ["firstLesson", "firstStage", "bassNotes"])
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
}
