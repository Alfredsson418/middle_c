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

    /// One mode, or every one with nil.
    public init(_ history: PracticeHistory, period: TrendPeriod, mode: String? = nil, today: Date, calendar: Calendar) {
        self.init(period: period, today: today, calendar: calendar) { history.activity(on: $0, mode: mode) }
    }

    /// Every mode of an instrument.
    public init(_ history: PracticeHistory, period: TrendPeriod, instrument: Instrument, today: Date, calendar: Calendar) {
        self.init(period: period, today: today, calendar: calendar) { history.activity(on: $0, instrument: instrument) }
    }

    private init(period: TrendPeriod, today: Date, calendar: Calendar, activity: (PracticeDay) -> PracticeActivity?) {
        func sum(from start: Date, to end: Date) -> (activity: PracticeActivity, days: Int, practised: Int) {
            var result = (activity: PracticeActivity(), days: 0, practised: 0)
            // By noon, so that a change of the clocks can't skip or repeat a day.
            var day = calendar.date(byAdding: .hour, value: 12, to: start)!
            while day < end {
                if let activity = activity(PracticeDay(day, calendar: calendar)) {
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
        let measure = Mastery.Measure(mode: mode)
        let scores = book.entries.filter { PracticeHistory.modeID(ofKey: $0.key) == mode && !Self.isPart($0.key) }
            .compactMap { Mastery.score($0.value, measure: measure) }
        seen = scores.count
        solid = scores.count { Mastery.tier(for: $0) >= 3 }
    }

    /// One degree of a scale (`scales:Eb-major:4`), or one piece of the kit in grooves (`drumGrooves:hit:snare`), which the scale or
    /// the groove itself already counts.
    static func isPart(_ key: String) -> Bool {
        key.hasPrefix("scales:") && key.split(separator: ":").count > 2 || key.hasPrefix("\(DrumSettings.groovesMode):hit:")
    }
}

extension Mastery.Measure {
    public init(mode: String) {
        self = switch mode {
        case "rhythm", DrumSettings.groovesMode, CrossRhythmItem.mode: .beatDistance
        case ScaleRunItem.mode: .unevenness
        case DynamicsItem.mode, ConnectionItem.mode, OrnamentItem.mode: .none
        default: .responseTime
        }
    }
}
