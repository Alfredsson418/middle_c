import Foundation
import Testing
@testable import MiddleCCore

@Suite struct ProgressTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        calendar.firstWeekday = 2
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 20) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private func history(_ practice: [(Date, String, Bool?)]) -> PracticeHistory {
        var history = PracticeHistory()
        for (date, mode, isCorrect) in practice {
            history.record(mode: mode, isCorrect: isCorrect, seconds: 30, on: PracticeDay(date, calendar: calendar))
        }
        return history
    }

    @Test func aDayPerStepEndingToday() {
        let today = date(2026, 4, 10)
        let trend = PracticeTrend(history([(today, "noteID", true), (date(2026, 3, 12), "chords", false),
                                           (date(2026, 3, 11), "noteID", true)]),
                                  period: .month, today: today, calendar: calendar)
        #expect(trend.steps.count == 30)
        #expect(trend.steps.last?.start == calendar.startOfDay(for: today))
        // 12 March is the first of the 30 days, over the change to summer time; 11 March belongs to the time before.
        #expect(trend.steps.first?.activity.answers == 1)
        #expect(trend.total.answers == 2 && trend.daysPractised == 2)
        #expect(trend.total.accuracy == 0.5)
        #expect(trend.before.answers == 1)
    }

    @Test(arguments: TrendPeriod.allCases) func everyDayIsCountedOnce(period: TrendPeriod) {
        let today = date(2026, 11, 18)
        let days = (0..<800).map { calendar.date(byAdding: .day, value: -$0, to: today)! }
        let trend = PracticeTrend(history(days.map { ($0, "noteID", true) }), period: period, today: today, calendar: calendar)
        let length = calendar.dateComponents([.day], from: trend.steps[0].start, to: calendar.startOfDay(for: today)).day! + 1
        #expect(trend.total.answers == length)
        #expect(trend.daysPractised == length)
        #expect(trend.before.answers == length)
        #expect(zip(trend.steps, trend.steps.dropFirst()).allSatisfy { $0.end == $1.start })
    }

    @Test func weeksBeginOnTheCalendarsFirstDay() {
        let trend = PracticeTrend(PracticeHistory(), period: .quarter, today: date(2026, 4, 10), calendar: calendar)
        #expect(trend.steps.last?.start == date(2026, 4, 6, hour: 0))
        #expect(trend.total.accuracy == nil)
    }

    @Test func oneModeOnly() {
        let today = date(2026, 4, 10)
        let trend = PracticeTrend(history([(today, "noteID", true), (today, "chords", false)]),
                                  period: .month, mode: "chords", today: today, calendar: calendar)
        #expect(trend.total.answers == 1 && trend.total.accuracy == 0)
    }

    @Test func resultsAreKeptWithEveryAnswer() throws {
        var book = StatsBook()
        let item = PracticeItem(pitch: SpelledPitch(.c, .natural, octave: 4), clef: .treble)
        for isCorrect in [true, true, false] {
            book.record(item, isCorrect: isCorrect, responseTime: .seconds(1), at: date(2026, 4, 10), calendar: calendar)
        }
        let copy = try JSONDecoder.stats.decode(StatsBook.self, from: JSONEncoder.stats.encode(book))
        let activity = try #require(copy.history.activity(on: PracticeDay(date(2026, 4, 10), calendar: calendar)))
        #expect(activity.judged == 3 && activity.correct == 2)
    }

    @Test func daysFromBeforeHaveNoAccuracy() throws {
        let old = try JSONDecoder().decode(PracticeActivity.self, from: Data(#"{"answers": 12, "seconds": 90}"#.utf8))
        #expect(old.answers == 12 && old.accuracy == nil)
    }

    @Test func standingCountsScalesNotTheirDegrees() {
        var good = NoteStats()
        for _ in 0..<10 { good.record(isCorrect: true, responseTime: .seconds(1), at: .now) }
        var bad = NoteStats()
        bad.record(isCorrect: false, responseTime: .seconds(1), at: .now)
        var book = StatsBook()
        book.entries = ["scales:C-major": good, "scales:C-major:4": bad, "scales:G-major": bad, "noteID:bass:C3": good]
        let scales = ModeStanding(book, mode: "scales")
        #expect(scales.seen == 2 && scales.solid == 1)
        #expect(ModeStanding(book, mode: "noteID").solid == 1)
        #expect(ModeStanding(book, mode: "chords").seen == 0)
    }

    @Test func tables() throws {
        var book = StatsBook()
        book.history = history([(date(2026, 4, 10), "noteID", true), (date(2026, 4, 9), "chords", nil)])
        #expect(StatsExport.dayTable(book) == """
            day,mode,answers,answers_with_result,correct,minutes\r
            2026-04-09,chords,1,,,0.5\r
            2026-04-10,noteID,1,1,1,0.5\r

            """)
        var stats = NoteStats()
        stats.record(isCorrect: true, responseTime: .seconds(1.25), at: Date(timeIntervalSince1970: 0))
        book.entries = ["noteID:bass:C#3": stats]
        #expect(StatsExport.itemTable(book).contains("noteID,bass:C#3,1,1,1.000,1.250,time_to_answer,1970-01-01T00:00:00Z\r\n"))
        #expect(StatsExport.csv([["a,b", "say \"hi\""]]) == "\"a,b\",\"say \"\"hi\"\"\"\r\n")
        #expect(try JSONDecoder.stats.decode(StatsBook.self, from: StatsExport.everything.data(from: book)) == book)
    }
}
