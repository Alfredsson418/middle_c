import Foundation
import Testing
@testable import MiddleCCore

@Suite("Looking back on a week")
struct LookBackTests {
    private let calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        calendar.firstWeekday = 2
        return calendar
    }()
    /// Monday 7 December 2026 is day 0.
    private func date(_ day: Int) -> Date { calendar.date(from: DateComponents(year: 2026, month: 12, day: 7 + day, hour: 18))! }
    private let items = Array(PracticeSettings().candidates().prefix(6))

    private func practise(_ book: inout StatsBook, _ items: [PracticeItem], day: Int, times: Int, seconds: Double) {
        book.beginWeek(date(day), calendar: calendar)
        for item in items {
            for _ in 0..<times { book.record(item, isCorrect: true, responseTime: .seconds(seconds), at: date(day), calendar: calendar) }
        }
    }
    private func look(_ book: StatsBook, on day: Int) -> LookBack? {
        LookBack(book, instrument: .piano, modes: ["noteID", "chords"], today: date(day), calendar: calendar)
    }

    @Test("What was learnt and what got faster is what the week added")
    func thisWeek() throws {
        var book = StatsBook()
        practise(&book, items, day: -5, times: 4, seconds: 4)
        practise(&book, Array(items.prefix(4)), day: 0, times: 5, seconds: 1.5)
        practise(&book, Array(items.prefix(1)), day: 1, times: 1, seconds: 1.5)
        let look = try #require(self.look(book, on: 2))
        #expect(!look.isLastWeek && look.daysPractised == 2)
        #expect(look.learnt.map(\.mode) == ["noteID"] && look.learnt.map(\.count) == [4])
        let faster = try #require(look.faster)
        #expect(faster.mode == "noteID" && faster.before == 4 && faster.after < 2.2)
        // Shorter than the week before: not a word about it.
        #expect(look.moreSeconds == nil && look.seconds < 96)
    }

    @Test("A new week still shows the last one, as it ended")
    func lastWeek() throws {
        var book = StatsBook()
        practise(&book, items, day: -5, times: 4, seconds: 4)
        practise(&book, items, day: 1, times: 5, seconds: 1.5)
        practise(&book, items, day: 3, times: 40, seconds: 1.5)
        let ended = try #require(look(book, on: 8))
        #expect(ended.isLastWeek && ended.learnt.map(\.count) == [6] && ended.moreSeconds != nil)
        // One day of the new week changes nothing about it.
        let more = PracticeSettings().candidates()[8]
        practise(&book, [more], day: 7, times: 9, seconds: 1)
        #expect(look(book, on: 8)?.learnt.map(\.count) == [6] && look(book, on: 8)?.faster == ended.faster)
        // Two do.
        practise(&book, [more], day: 8, times: 1, seconds: 1)
        #expect(look(book, on: 8)?.isLastWeek == false && look(book, on: 8)?.learnt.map(\.count) == [1])
        #expect(book.weekStarts.map(\.day) == ["2026-12-07", "2026-12-14"])
    }

    @Test("Without practice there's nothing to look back on, and nothing slower is mentioned")
    func little() throws {
        #expect(look(StatsBook(), on: 0) == nil)
        var book = StatsBook()
        practise(&book, items, day: -5, times: 6, seconds: 1)
        #expect(look(book, on: 20) == nil)
        practise(&book, items, day: 0, times: 3, seconds: 4)
        practise(&book, items, day: 1, times: 3, seconds: 4)
        let look = try #require(self.look(book, on: 1))
        #expect(look.faster == nil && look.learnt.isEmpty)
        // A file from before weeks were kept.
        book.weekStarts = []
        #expect(self.look(book, on: 1)?.learnt.isEmpty == true)
    }

    @Test("What to try next: what's been left for a while, or has the most on its way")
    func next() {
        var book = StatsBook()
        let chord = ChordSettings().candidates()[0]
        book.record(chord, isCorrect: true, responseTime: .seconds(1), at: date(-9), calendar: calendar)
        practise(&book, items, day: 0, times: 1, seconds: 9)
        practise(&book, items, day: 1, times: 1, seconds: 9)
        #expect(look(book, on: 1)?.next == LookBack.Next(mode: "chords", reason: .notLately))
        book.record(chord, isCorrect: true, responseTime: .seconds(1), at: date(1), calendar: calendar)
        #expect(look(book, on: 1)?.next?.mode == "noteID")
    }

    @Test("Milestones of the week, and it all survives saving")
    func storage() throws {
        var book = StatsBook()
        practise(&book, items, day: 0, times: 1, seconds: 2)
        book.keep([Milestone.all[0]], on: PracticeDay(date(-4), calendar: calendar))
        book.keep([Milestone.all[1]], on: PracticeDay(date(1), calendar: calendar))
        #expect(look(book, on: 2)?.milestones.map(\.id) == [Milestone.all[1].id])
        let encoder = JSONEncoder(), decoder = JSONDecoder()
        #expect(try decoder.decode(StatsBook.self, from: encoder.encode(book)).weekStarts == book.weekStarts)
    }
}
