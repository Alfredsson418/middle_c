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

    @Test("Time runs from answer to answer; after a break only the answer itself counts",
          arguments: [(2.0, nil, 2.0), (2, 3.5, 3.5), (2, 60, 60), (2, 61, 2), (90, 91, 60), (-1, nil, 0)] as [(Double, Double?, Double)])
    func time(answering: Double, gap: Double?, expected: Double) {
        #expect(PracticeActivity.seconds(answering: answering, sinceLastAnswer: gap) == expected)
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

@Suite("Daily session")
struct DailySessionTests {
    let start = ContinuousClock.now
    func session() -> DailySession {
        DailySession(blocks: [DailyBlock(mode: "noteID", minutes: 3), DailyBlock(mode: "chords", minutes: 2)], day: day(date(2026, 6, 15)))!
    }

    @Test("Time counts on screen only, and a minute at most without an answer")
    func clock() {
        var session = session()
        #expect(session.remaining(at: start + .seconds(30)) == 180)
        session.resume(at: start)
        #expect(session.remaining(at: start + .seconds(30)) == 150)
        session.pause(at: start + .seconds(30))
        #expect(session.remaining(at: start + .seconds(500)) == 150)
        session.resume(at: start + .seconds(500))
        #expect(session.remaining(at: start + .seconds(900)) == 90)
        session.record(mode: "noteID", isCorrect: true, at: start + .seconds(900))
        #expect(session.remaining(at: start + .seconds(910)) == 80)
    }

    @Test("Answers go to the current block, also after its time is up, until you go on")
    func blocks() {
        var session = session()
        session.record(mode: "noteID", isCorrect: true, at: start)
        #expect(session.results[0].answers == 0)
        session.resume(at: start)
        for i in 1...5 { session.record(mode: "noteID", isCorrect: i != 2, at: start + .seconds(50 * i)) }
        session.record(mode: "chords", isCorrect: true, at: start + .seconds(251))
        #expect(session.remaining(at: start + .seconds(251)) == 0 && session.index == 0)
        #expect(session.results[0].answers == 5 && session.results[0].correct == 4)
        #expect(session.next?.mode == "chords")
        session.advance(at: start + .seconds(260))
        #expect(session.results[0].seconds == 260)
        #expect(session.current?.mode == "chords" && session.next == nil)
        #expect(session.remaining(at: start + .seconds(270)) == 110)
        session.advance(at: start + .seconds(280))
        #expect(session.isFinished && session.current == nil)
        let done = session
        session.advance(at: start + .seconds(290))
        session.resume(at: start + .seconds(290))
        #expect(session == done)
    }

    @Test("Is saved with the stats, paused; a damaged one is dropped without losing them")
    func storage() throws {
        var book = StatsBook()
        book.record(PracticeItem(pitch: SpelledPitch("C3")!, clef: .bass), isCorrect: true, responseTime: .seconds(2), at: .now)
        var session = session()
        session.resume(at: start)
        session.record(mode: "noteID", isCorrect: true, at: start + .seconds(20))
        book.dailySession = session
        let data = try JSONEncoder.stats.encode(book)
        let loaded = try JSONDecoder.stats.decode(StatsBook.self, from: data)
        session.pause(at: start + .seconds(20))
        #expect(loaded.dailySession == session)

        let damaged = String(decoding: data, as: UTF8.self).replacing(/"index"\s*:\s*0/, with: "\"index\":7")
        let rest = try JSONDecoder.stats.decode(StatsBook.self, from: Data(damaged.utf8))
        #expect(rest.dailySession == nil && rest.history == book.history)
        #expect(DailySession(blocks: [], day: day(.now)) == nil)
    }

    @Test("Settings: odd lengths fall back, left-out modes are kept")
    func settings() throws {
        var settings = PracticeSettings()
        settings.daily.minutes = 15
        settings.daily.setIncluded(false, "chords")
        let loaded = try JSONDecoder().decode(PracticeSettings.self, from: JSONEncoder().encode(settings))
        #expect(loaded.daily == settings.daily && !loaded.daily.includes("chords") && loaded.daily.includes("rhythm"))
        #expect(try JSONDecoder().decode(DailySettings.self, from: Data(#"{"minutes":7}"#.utf8)) == DailySettings())
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: Data("{}".utf8)).daily == DailySettings())
    }
}

@Suite("Practice reminders")
struct ReminderTests {
    /// Monday 15 June 2026, noon.
    let now = date(2026, 6, 15)
    func settings(_ change: (inout ReminderSettings) -> Void = { _ in }) -> ReminderSettings {
        var settings = ReminderSettings()
        settings.isOn = true
        change(&settings)
        return settings
    }
    func changes(_ existing: [ReminderChanges.Existing], _ settings: ReminderSettings, practised: Bool = false,
                 at time: Date? = nil) -> ReminderChanges {
        ReminderChanges(existing: existing, settings: settings, now: time ?? now, practisedToday: practised, calendar: calendar)
    }

    @Test("Two weeks ahead, on the chosen days, without today once it's passed or practised")
    func dates() {
        let every = settings().dates(after: now, practisedToday: false, calendar: calendar)
        #expect(every.count == 14 && every.first == date(2026, 6, 15, 18) && every.last == date(2026, 6, 28, 18))
        #expect(settings().dates(after: now, practisedToday: true, calendar: calendar).first == date(2026, 6, 16, 18))
        #expect(settings { $0.hour = 9 }.dates(after: now, practisedToday: false, calendar: calendar).first == date(2026, 6, 16, 9))
        // Sundays and Wednesdays.
        #expect(settings { $0.weekdays = [1, 4] }.dates(after: now, practisedToday: false, calendar: calendar).map(day)
            == [17, 21, 24, 28].map { day(date(2026, 6, $0)) })
        #expect(settings { $0.weekdays = [] }.dates(after: now, practisedToday: false, calendar: calendar).isEmpty)
        #expect(ReminderSettings().dates(after: now, practisedToday: false, calendar: calendar).isEmpty)
        // Still six o'clock after the clocks go back on 25 October.
        #expect(settings().dates(after: date(2026, 10, 24), practisedToday: false, calendar: calendar)
            .allSatisfy { calendar.component(.hour, from: $0) == 18 })
    }

    @Test("Nothing changes when the list is right; it's topped up as days go by and missed ones go")
    func keeps() {
        let list = settings().dates(after: now, practisedToday: false, calendar: calendar).enumerated()
            .map { ReminderChanges.Existing(id: "\($0)", due: $1, isCompleted: false) }
        #expect(changes(list, settings()) == changes([], settings { $0.isOn = false }))
        // Later the same evening it stays, overdue.
        #expect(changes(list, settings(), at: date(2026, 6, 15, 20)).remove.isEmpty)
        let later = changes(list, settings(), at: date(2026, 6, 17))
        #expect(later.remove == ["0", "1"] && later.add == [date(2026, 6, 29, 18), date(2026, 6, 30, 18)] && later.complete.isEmpty)
    }

    @Test("Practising ticks off today; ticking it off elsewhere doesn't bring it back")
    func completes() {
        let today = date(2026, 6, 15, 18)
        let open = changes([.init(id: "a", due: today, isCompleted: false)], settings(), practised: true)
        #expect(open.complete == ["a"] && open.remove.isEmpty && open.add.first == date(2026, 6, 16, 18))
        let ticked = changes([.init(id: "a", due: today, isCompleted: true)], settings())
        #expect(ticked.complete.isEmpty && ticked.remove.isEmpty && ticked.add.first == date(2026, 6, 16, 18))
    }

    @Test("A new time replaces the reminders; copies are removed; off removes them all")
    func replaces() {
        let list = [ReminderChanges.Existing(id: "a", due: date(2026, 6, 16, 18), isCompleted: false),
                    .init(id: "b", due: date(2026, 6, 16, 18), isCompleted: false)]
        #expect(changes(list, settings()).remove == ["b"])
        let moved = changes(list, settings { $0.hour = 20 })
        #expect(moved.remove == ["a", "b"] && moved.add.count == 14)
        // Moved from this morning to tonight.
        let tonight = changes([.init(id: "a", due: date(2026, 6, 15, 9), isCompleted: false)], settings())
        #expect(tonight.remove == ["a"] && tonight.add.first == date(2026, 6, 15, 18))
        let off = changes(list, ReminderSettings())
        #expect(off.remove == ["a", "b"] && off.add.isEmpty)
    }

    @Test("Settings survive saving, and odd values are put right")
    func storage() throws {
        var daily = DailySettings()
        daily.reminder = settings { $0.place = .allDevices; $0.hour = 7; $0.minute = 30; $0.weekdays = [2, 4] }
        #expect(try JSONDecoder().decode(DailySettings.self, from: JSONEncoder().encode(daily)) == daily)
        let odd = try JSONDecoder().decode(ReminderSettings.self, from: Data(#"{"isOn":true,"place":"moon","hour":99,"weekdays":[0,3,9]}"#.utf8))
        #expect(odd == settings { $0.hour = 23; $0.weekdays = [3] })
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
