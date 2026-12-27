import Foundation

/// A calendar day as it was where the practice happened: "2026-12-27". Text, so it stays that day when the time zone
/// changes later.
public struct PracticeDay: Sendable, Hashable, Comparable {
    public let id: String

    public init(_ date: Date, calendar: Calendar) {
        // Always Gregorian numbers, whatever calendar the Mac shows.
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let parts = gregorian.dateComponents([.year, .month, .day], from: date)
        func padded(_ number: Int?, _ width: Int) -> String {
            let text = String(number ?? 0)
            return String(repeating: "0", count: max(0, width - text.count)) + text
        }
        id = "\(padded(parts.year, 4))-\(padded(parts.month, 2))-\(padded(parts.day, 2))"
    }

    public init(id: String) { self.id = id }

    public static func < (a: PracticeDay, b: PracticeDay) -> Bool { a.id < b.id }
}

/// What was practised in one mode on one day.
public struct PracticeActivity: Codable, Sendable, Equatable {
    /// Notes, chords, phrases or rhythms answered.
    public var answers = 0
    /// Time spent practising. Zero with zero answers means the day is only known from last-seen dates.
    public var seconds = 0.0
    /// Answers whose result was kept, and how many of them were right. Fewer than `answers` on days from before
    /// results were kept.
    public var judged = 0
    public var correct = 0

    /// Nil when no results were kept.
    public var accuracy: Double? { judged == 0 ? nil : Double(correct) / Double(judged) }

    /// One answer counts for at most this long, so a coffee break doesn't count as practice.
    public static let maxSecondsPerAnswer = 60.0

    /// Practice time for one answer: since the answer before, so that taking in the right one counts as well. After a
    /// break, only the time spent on the answer itself.
    public static func seconds(answering: Double, sinceLastAnswer: Double?) -> Double {
        guard let gap = sinceLastAnswer, gap <= maxSecondsPerAnswer else { return min(max(0, answering), maxSecondsPerAnswer) }
        return max(gap, min(answering, maxSecondsPerAnswer))
    }

    public init() {}

    private enum CodingKeys: String, CodingKey { case answers, seconds, judged, correct }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        answers = max(0, try c.decodeIfPresent(Int.self, forKey: .answers) ?? 0)
        seconds = max(0, try c.decodeIfPresent(Double.self, forKey: .seconds) ?? 0)
        judged = max(0, try c.decodeIfPresent(Int.self, forKey: .judged) ?? 0)
        correct = min(judged, max(0, try c.decodeIfPresent(Int.self, forKey: .correct) ?? 0))
    }

    public static func + (a: PracticeActivity, b: PracticeActivity) -> PracticeActivity {
        var sum = a
        sum.answers += b.answers
        sum.seconds += b.seconds
        sum.judged += b.judged
        sum.correct += b.correct
        return sum
    }

    /// 0…3 for colouring: under 5 minutes, 5, 10, 20 and up. Fixed, so a square means the same next year.
    public var level: Int { [5.0, 10, 20].count { seconds / 60 >= $0 } }
    public static let levelNames = ["Under 5 min", "5–10 min", "10–20 min", "20 min or more"]
}

/// Practice per day and mode, kept in the stats file.
public struct PracticeHistory: Codable, Sendable, Equatable {
    /// Day id, then mode id (the stats keys' prefix, as `noteID`).
    public private(set) var days: [String: [String: PracticeActivity]] = [:]

    public init() {}

    public init(from decoder: any Decoder) throws {
        days = try decoder.singleValueContainer().decode([String: [String: PracticeActivity]].self)
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(days)
    }

    /// The part of a stats key that names its mode.
    public static func modeID(ofKey key: String) -> String { String(key.prefix { $0 != ":" }) }

    public mutating func record(mode: String, isCorrect: Bool? = nil, seconds: Double, sinceLastAnswer: Double? = nil, on day: PracticeDay) {
        var activity = days[day.id]?[mode] ?? PracticeActivity()
        activity.answers += 1
        if let isCorrect {
            activity.judged += 1
            if isCorrect { activity.correct += 1 }
        }
        activity.seconds += PracticeActivity.seconds(answering: seconds, sinceLastAnswer: sinceLastAnswer)
        days[day.id, default: [:]][mode] = activity
    }

    /// Time that was measured, such as playing a song: it counts in full. `isCorrect` is nil when it wasn't played to the end.
    public mutating func record(mode: String, isCorrect: Bool?, playedSeconds: Double, on day: PracticeDay) {
        var activity = days[day.id]?[mode] ?? PracticeActivity()
        activity.answers += 1
        if let isCorrect {
            activity.judged += 1
            if isCorrect { activity.correct += 1 }
        }
        activity.seconds += max(0, playedSeconds)
        days[day.id, default: [:]][mode] = activity
    }

    /// For stats from before days were kept: each item's last-seen date proves practice on that day, though not how much.
    static func recovered(from entries: [String: NoteStats], calendar: Calendar) -> PracticeHistory {
        var history = PracticeHistory()
        for (key, stats) in entries {
            guard let seen = stats.lastSeen else { continue }
            history.days[PracticeDay(seen, calendar: calendar).id, default: [:]][modeID(ofKey: key)] = PracticeActivity()
        }
        return history
    }

    /// Everything practised on a day, or nil for a day off.
    public func activity(on day: PracticeDay) -> PracticeActivity? {
        days[day.id].map { $0.values.reduce(PracticeActivity(), +) }
    }

    /// One mode's practice on a day, or every mode's with nil.
    public func activity(on day: PracticeDay, mode: String?) -> PracticeActivity? {
        guard let mode else { return activity(on: day) }
        return days[day.id]?[mode]
    }

    /// Everything on one instrument on a day.
    public func activity(on day: PracticeDay, instrument: Instrument) -> PracticeActivity? {
        guard let modes = days[day.id]?.filter({ Instrument(mode: $0.key) == instrument }), !modes.isEmpty else { return nil }
        return modes.values.reduce(PracticeActivity(), +)
    }

    public func lastDay(ofMode mode: String) -> PracticeDay? {
        days.filter { $0.value[mode] != nil }.keys.max().map(PracticeDay.init(id:))
    }

    /// Days in a row up to today. Today not being practised yet doesn't break it.
    public func streak(today: Date, calendar: Calendar) -> Int {
        var count = 0
        var date = today
        if days[PracticeDay(date, calendar: calendar).id] == nil { date = calendar.date(byAdding: .day, value: -1, to: date)! }
        while days[PracticeDay(date, calendar: calendar).id] != nil {
            count += 1
            date = calendar.date(byAdding: .day, value: -1, to: date)!
        }
        return count
    }

    /// Days practised among the last `count`, today included.
    public func daysPractised(inLast count: Int, today: Date, calendar: Calendar) -> Int {
        (0..<count).count { back in
            days[PracticeDay(calendar.date(byAdding: .day, value: -back, to: today)!, calendar: calendar).id] != nil
        }
    }
}

/// The practice calendar's layout: a column per week, a row per weekday from the calendar's first, ending this week.
public struct PracticeCalendar: Sendable, Equatable {
    /// `weeks[column][row]`; nil for days still to come.
    public let weeks: [[Date?]]
    /// Columns in which a month starts, with a date in that month.
    public let monthStarts: [(column: Int, date: Date)]

    public init(weekCount: Int, today: Date, calendar: Calendar) {
        let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: today) ?? today
        let row = (calendar.component(.weekday, from: noon) - calendar.firstWeekday + 7) % 7
        let start = calendar.date(byAdding: .day, value: -row - 7 * (weekCount - 1), to: noon)!
        weeks = (0..<weekCount).map { week in
            (0..<7).map { day in
                let date = calendar.date(byAdding: .day, value: week * 7 + day, to: start)!
                return date <= noon ? date : nil
            }
        }
        var starts: [(column: Int, date: Date)] = []
        for (column, week) in weeks.enumerated() {
            if let first = week.compactMap({ $0 }).first(where: { calendar.component(.day, from: $0) == 1 }) {
                starts.append((column, first))
            }
        }
        monthStarts = starts
    }

    public static func == (a: PracticeCalendar, b: PracticeCalendar) -> Bool { a.weeks == b.weeks }
}
