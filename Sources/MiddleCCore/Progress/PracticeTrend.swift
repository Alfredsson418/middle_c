import Foundation

/// How far back to look, and what one bar or point stands for.
public enum TrendPeriod: String, CaseIterable, Sendable {
    case month, quarter, year

    public var title: String {
        switch self {
        case .month: "30 Days"
        case .quarter: "13 Weeks"
        case .year: "12 Months"
        }
    }

    /// A bar per day, week or month.
    public var component: Calendar.Component {
        switch self {
        case .month: .day
        case .quarter: .weekOfYear
        case .year: .month
        }
    }

    var count: Int {
        switch self {
        case .month: 30
        case .quarter: 13
        case .year: 12
        }
    }
}

/// Practice over a period, in steps, with the same number of days before it to compare with.
public struct PracticeTrend: Sendable, Equatable {
    public struct Step: Sendable, Equatable, Identifiable {
        /// The first day, at midnight.
        public let start: Date
        /// The first day of the next step.
        public let end: Date
        public let activity: PracticeActivity
        public var id: Date { start }
    }

    public let steps: [Step]
    public let total: PracticeActivity
    public let daysPractised: Int
    /// As many days, right before: today counts as a whole day in both.
    public let before: PracticeActivity

    public init(_ history: PracticeHistory, period: TrendPeriod, mode: String? = nil, today: Date, calendar: Calendar) {
        func sum(from start: Date, to end: Date) -> (activity: PracticeActivity, days: Int, practised: Int) {
            var result = (activity: PracticeActivity(), days: 0, practised: 0)
            // By noon, so that a change of the clocks can't skip or repeat a day.
            var day = calendar.date(byAdding: .hour, value: 12, to: start)!
            while day < end {
                if let activity = history.activity(on: PracticeDay(day, calendar: calendar), mode: mode) {
                    result.activity = result.activity + activity
                    result.practised += 1
                }
                result.days += 1
                day = calendar.date(byAdding: .day, value: 1, to: day)!
            }
            return result
        }

        let current = calendar.dateInterval(of: period.component, for: today)!.start
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: today))!
        var days = 0, practised = 0
        let steps = (0..<period.count).map { index in
            let start = calendar.date(byAdding: period.component, value: index - period.count + 1, to: current)!
            let end = calendar.date(byAdding: period.component, value: 1, to: start)!
            let part = sum(from: start, to: min(end, tomorrow))
            days += part.days
            practised += part.practised
            return Step(start: start, end: end, activity: part.activity)
        }
        self.steps = steps
        total = steps.reduce(PracticeActivity()) { $0 + $1.activity }
        daysPractised = practised
        let first = steps[0].start
        before = sum(from: calendar.date(byAdding: .day, value: -days, to: first)!, to: first).activity
    }
}

/// How far a mode has come, whatever the period.
public struct ModeStanding: Sendable, Equatable {
    /// Notes, chords, scales… answered at least once.
    public let seen: Int
    /// Of those, rated Solid or Mastered in the heatmaps.
    public let solid: Int

    public init(_ book: StatsBook, mode: String) {
        let scores = book.entries.filter { PracticeHistory.modeID(ofKey: $0.key) == mode && !Self.isPart($0.key) }
            .compactMap { Mastery.score($0.value, measure: Mastery.Measure(statsKey: $0.key)) }
        seen = scores.count
        solid = scores.count { Mastery.tier(for: $0) >= 3 }
    }

    /// One degree of a scale (`scales:Eb-major:4`), or one piece of the kit in grooves (`drums:hit:snare`), which the scale or
    /// the groove itself already counts.
    static func isPart(_ key: String) -> Bool {
        key.hasPrefix("scales:") && key.split(separator: ":").count > 2 || key.hasPrefix("\(DrumSettings.mode):hit:")
    }
}

extension Mastery.Measure {
    /// What's kept under a key: in Finger Drumming, the time to find a pad but the distance from the beat in grooves.
    public init(statsKey key: String) {
        let mode = PracticeHistory.modeID(ofKey: key)
        if mode == DrumSettings.mode {
            self = key.hasPrefix("\(mode):pad:") ? .responseTime : .beatDistance
        } else {
            self.init(mode: mode)
        }
    }

    public init(mode: String) { self = mode == "rhythm" ? .beatDistance : .responseTime }
}
