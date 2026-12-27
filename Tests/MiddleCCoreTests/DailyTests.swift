import Foundation
import Testing
@testable import MiddleCCore

private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Stockholm")!
    calendar.firstWeekday = 2
    return calendar
}()

private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

private func day(_ date: Date) -> PracticeDay { PracticeDay(date, calendar: calendar) }

@Suite("Practice history")
struct PracticeHistoryTests {
    @Test("A day is the local one, up to midnight")
    func days() {
        #expect(day(date(2026, 3, 5, 0)).id == "2026-03-05")
        #expect(day(date(2026, 12, 27, 23)).id == "2026-12-27")
        #expect(day(date(2026, 9, 30)) < day(date(2026, 10, 1)))
    }

    @Test("Answers add up per day and mode; one long pause counts as a minute")
    func recording() throws {
        var book = StatsBook()
        let note = PracticeItem(pitch: SpelledPitch("C3")!, clef: .bass)
        book.record(note, isCorrect: true, responseTime: .seconds(2), at: date(2026, 5, 1), calendar: calendar)
        book.record(note, isCorrect: false, responseTime: .seconds(900), at: date(2026, 5, 1), calendar: calendar)
        let pattern = RhythmPattern(beatsPerBar: 4, bars: [[.quarter, .quarter, .half]])!
        var run = RhythmRun(pattern: pattern, grid: BeatGrid(start: .now, bpm: 60))
        run.advance(to: run.end + .seconds(1))
        book.record(run, at: date(2026, 5, 1), calendar: calendar)
        let modes = try #require(book.history.days["2026-05-01"])
        #expect(modes["noteID"]?.answers == 2 && modes["noteID"]?.seconds == 62)
        // A bar counted in, a bar played.
        #expect(modes["rhythm"]?.answers == 1 && abs(modes["rhythm"]!.seconds - 8) < 1e-6)
        #expect(book.history.activity(on: day(date(2026, 5, 1)))?.answers == 3)
        #expect(book.history.activity(on: day(date(2026, 5, 2))) == nil)
    }

    @Test("Survives saving; older files get their days back from last-seen dates")
    func storage() throws {
        var book = StatsBook()
        book.record(PracticeItem(pitch: SpelledPitch("C3")!, clef: .bass), isCorrect: true, responseTime: .seconds(2), at: .now)
        let saved = try JSONEncoder.stats.encode(book)
        #expect(try JSONDecoder.stats.decode(StatsBook.self, from: saved).history == book.history)

        let old = #"{"version":2,"entries":{"chords:C-major-symbol":{"attempts":3,"correct":2,"lastSeen":"2026-04-10T12:00:00Z"},"scales:C-major":{"attempts":1,"correct":1}}}"#
        let recovered = try JSONDecoder.stats.decode(StatsBook.self, from: Data(old.utf8)).history
        #expect(recovered.days == ["2026-04-10": ["chords": PracticeActivity()]])
    }

    @Test("Streak: today may still be to come, a gap ends it, a clock change doesn't")
    func streak() {
        var history = PracticeHistory()
        // The clocks go forward on 29 March 2026.
        for d in [25, 27, 28, 29, 30] { history.record(mode: "noteID", seconds: 60, on: day(date(2026, 3, d))) }
        #expect(history.streak(today: date(2026, 3, 30, 23), calendar: calendar) == 4)
        #expect(history.streak(today: date(2026, 3, 31, 0), calendar: calendar) == 4)
        #expect(history.streak(today: date(2026, 4, 1), calendar: calendar) == 0)
        #expect(history.daysPractised(inLast: 7, today: date(2026, 3, 31), calendar: calendar) == 5)
    }

    @Test("Levels", arguments: [(0.0, 0), (4.9, 0), (5, 1), (10, 2), (19.9, 2), (20, 3), (90, 3)])
    func levels(minutes: Double, level: Int) {
        var activity = PracticeActivity()
        activity.seconds = minutes * 60
        #expect(activity.level == level)
    }

    @Test("The calendar ends today, starts weeks on the right weekday, and has every day once")
    func layout() {
        // A Wednesday.
        let layout = PracticeCalendar(weekCount: 53, today: date(2026, 12, 30, 1), calendar: calendar)
        #expect(layout.weeks.count == 53)
        #expect(layout.weeks.last!.map { $0 != nil } == [true, true, true, false, false, false, false])
        let days = layout.weeks.flatMap { $0 }.compactMap { $0 }.map(day)
        #expect(days.last == day(date(2026, 12, 30)))
        #expect(Set(days).count == 52 * 7 + 3 && days == days.sorted())
        #expect(layout.weeks.allSatisfy { calendar.component(.weekday, from: $0[0]!) == 2 })
        #expect(layout.monthStarts.count == 12)
    }
}

@Suite("Daily planner")
struct DailyPlannerTests {
    let modes = ["noteID", "geography", "chords", "scales", "rhythm"]
    let today = date(2026, 6, 15)

    @Test("Blocks fill the session, each mode once", arguments: DailyPlanner.sessionMinutes)
    func fills(minutes: Int) {
        var rng = SeededRandomNumberGenerator(seed: 1)
        for count in 1...modes.count {
            let plan = DailyPlanner().plan(minutes: minutes, modes: Array(modes.prefix(count)), book: StatsBook(), today: today,
                                           calendar: calendar, using: &rng)
            #expect(plan.reduce(0) { $0 + $1.minutes } == minutes)
            #expect(Set(plan.map(\.mode)).count == plan.count)
            #expect(plan.allSatisfy { $0.minutes >= 2 })
        }
        #expect(DailyPlanner().plan(minutes: minutes, modes: [], book: StatsBook(), today: today, calendar: calendar, using: &rng).isEmpty)
    }

    @Test("Weak modes and ones left alone for a while weigh more")
    func weights() {
        var book = StatsBook()
        func add(_ mode: String, correct: Int, daysAgo: Int) {
            var stats = NoteStats()
            (stats.attempts, stats.correct) = (20, correct)
            book.entries["\(mode):x"] = stats
            book.history.record(mode: mode, seconds: 60, on: day(calendar.date(byAdding: .day, value: -daysAgo, to: today)!))
        }
        add("chords", correct: 20, daysAgo: 0)
        add("scales", correct: 5, daysAgo: 0)
        add("noteID", correct: 20, daysAgo: 4)
        add("geography", correct: 20, daysAgo: 40)
        func weight(_ mode: String) -> Double { DailyPlanner().weight(of: mode, book: book, today: today, calendar: calendar) }
        #expect(weight("scales") > weight("chords") + 0.5)
        #expect(weight("noteID") > weight("chords") + 0.5)
        #expect(weight("geography") > weight("noteID"))
        #expect(weight("chords") >= DailyPlanner.floor)
    }
}
