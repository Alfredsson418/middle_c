import Foundation

/// The statistics as they were when a week began, to see what the week added. Only what a look back needs.
public struct WeekStart: Codable, Sendable, Equatable {
    /// The week's first day.
    public let day: String
    /// Items that were known then.
    let known: Set<String>
    /// Each item's average time then.
    let times: [String: Double]

    init(day: PracticeDay, entries: [String: NoteStats]) {
        self.day = day.id
        known = Self.known(entries)
        times = entries.compactMapValues(\.averageResponseTime)
    }

    /// Learnt, whatever its mode measures. The parts of a scale or a groove don't count beside the whole.
    static func known(_ entries: [String: NoteStats]) -> Set<String> {
        Set(entries.filter { !ModeStanding.isPart($0.key) && SmallSteps.isLearnt($0.value, measure: Mastery.Measure(mode: PracticeHistory.modeID(ofKey: $0.key))) }.keys)
    }
}

extension StatsBook {
    /// Call before recording: the first time in a week it keeps how things were. This week's and last week's are enough.
    public mutating func beginWeek(_ date: Date, calendar: Calendar) {
        let day = PracticeDay(LookBack.start(of: date, calendar: calendar), calendar: calendar)
        guard !weekStarts.contains(where: { $0.day == day.id }) else { return }
        weekStarts = (weekStarts + [WeekStart(day: day, entries: entries)]).suffix(2)
    }
}

/// A week in a few lines: how much, what was learnt, what got faster, and something to try next. It only tells what there is to
/// be glad about: a slower or shorter week goes unmentioned.
public struct LookBack: Sendable, Equatable {
    public struct Faster: Sendable, Equatable {
        public let mode: String
        public let before: Double
        public let after: Double
        public var measure: Mastery.Measure { Mastery.Measure(mode: mode) }
    }

    /// Something to come back to, and why.
    public struct Next: Sendable, Equatable {
        public enum Reason: Sendable, Equatable {
            case notLately
            /// This many are still on their way.
            case onTheirWay(Int)
        }
        public let mode: String
        public let reason: Reason
    }

    /// The whole of last week; otherwise this one so far.
    public let isLastWeek: Bool
    public let daysPractised: Int
    public let seconds: Double
    /// How much more than the week before; nil if it wasn't.
    public let moreSeconds: Double?
    /// Newly learnt, counted per mode, the most first.
    public let learnt: [(mode: String, count: Int)]
    public let faster: Faster?
    public let milestones: [Milestone]
    public let next: Next?

    /// A new week shows nothing much at first, so until this many days are practised it's last week that's looked back on.
    static let daysBeforeThisWeek = 2
    /// At least a tenth better: less could be chance.
    static let leastGain = 0.1
    /// Of this many items, so it isn't one note that had a good day.
    static let leastItems = 3

    static func start(of date: Date, calendar: Calendar) -> Date { calendar.dateInterval(of: .weekOfYear, for: date)!.start }

    /// Nil when there was nothing in either week.
    public init?(_ book: StatsBook, instrument: Instrument, modes: [String], today: Date, calendar: Calendar) {
        let thisWeek = Self.start(of: today, calendar: calendar)
        func week(_ back: Int) -> [PracticeDay] {
            let noon = calendar.date(byAdding: .hour, value: 12, to: thisWeek)!
            return (0..<7).map { PracticeDay(calendar.date(byAdding: .day, value: $0 - 7 * back, to: noon)!, calendar: calendar) }
        }
        func activities(_ days: [PracticeDay]) -> [PracticeActivity] { days.compactMap { book.history.activity(on: $0, instrument: instrument) } }

        let current = activities(week(0)), last = activities(week(1))
        isLastWeek = current.count < Self.daysBeforeThisWeek && !last.isEmpty
        let shown = isLastWeek ? last : current, days = week(isLastWeek ? 1 : 0)
        guard !shown.isEmpty else { return nil }
        daysPractised = shown.count
        let seconds = shown.reduce(0) { $0 + $1.seconds }, before = activities(week(isLastWeek ? 2 : 1)).reduce(0) { $0 + $1.seconds }
        self.seconds = seconds
        // Less than a minute isn't worth a sentence, and half a week against a whole one says nothing unless it's more.
        moreSeconds = before > 0 && seconds - before >= 60 ? seconds - before : nil

        let start = book.weekStarts.first { $0.day == days[0].id }
        let end = isLastWeek ? book.weekStarts.first { $0.day == week(0)[0].id } : nil
        func isShown(_ key: String) -> Bool { Instrument(mode: PracticeHistory.modeID(ofKey: key)) == instrument }
        let knownNow = end?.known ?? WeekStart.known(book.entries), timesNow = end?.times ?? book.entries.compactMapValues(\.averageResponseTime)
        let new = start.map { knownNow.subtracting($0.known).filter(isShown) } ?? []
        learnt = Dictionary(grouping: new, by: PracticeHistory.modeID(ofKey:)).map { (mode: $0.key, count: $0.value.count) }
            .sorted { ($1.count, $0.mode) < ($0.count, $1.mode) }

        // Only what was practised that week: the rest is as it was, and would hide it.
        let changed = (start?.times ?? [:]).compactMap { key, time in timesNow[key].flatMap { $0 != time && isShown(key) && !ModeStanding.isPart(key) ? (key, time, $0) : nil } }
        faster = Dictionary(grouping: changed) { PracticeHistory.modeID(ofKey: $0.0) }.compactMap { mode, items in
            let count = Double(items.count), before = items.reduce(0) { $0 + $1.1 } / count, after = items.reduce(0) { $0 + $1.2 } / count
            return items.count >= Self.leastItems && after <= before * (1 - Self.leastGain) ? Faster(mode: mode, before: before, after: after) : nil
        }
        .min { ($0.after / $0.before, $0.mode) < ($1.after / $1.before, $1.mode) }

        let ids = Set(days.map(\.id)), kept = book.milestones ?? [:]
        milestones = Milestone.milestones(on: instrument).filter { milestone in kept[milestone.id].map(ids.contains) ?? false }
        next = Self.next(book, modes: modes, today: today, calendar: calendar)
    }

    /// Among the modes that have been begun: what's been left for a week or more, or else has the most on its way.
    private static func next(_ book: StatsBook, modes: [String], today: Date, calendar: Calendar) -> Next? {
        let weekAgo = PracticeDay(calendar.date(byAdding: .day, value: -7, to: today)!, calendar: calendar)
        let begun = modes.compactMap { mode in book.history.lastDay(ofMode: mode).map { (mode: mode, last: $0, standing: ModeStanding(book, mode: mode)) } }
            .filter { $0.standing.seen > 0 }
        if let left = begun.filter({ $0.last <= weekAgo }).min(by: { ($0.last, $0.mode) < ($1.last, $1.mode) }) { return Next(mode: left.mode, reason: .notLately) }
        let most = begun.max { ($0.standing.seen - $0.standing.solid, $1.mode) < ($1.standing.seen - $1.standing.solid, $0.mode) }
        return most.flatMap { $0.standing.seen > $0.standing.solid ? Next(mode: $0.mode, reason: .onTheirWay($0.standing.seen - $0.standing.solid)) : nil }
    }

    public static func == (a: LookBack, b: LookBack) -> Bool {
        a.isLastWeek == b.isLastWeek && a.daysPractised == b.daysPractised && a.seconds == b.seconds && a.moreSeconds == b.moreSeconds
            && a.learnt.elementsEqual(b.learnt, by: ==) && a.faster == b.faster && a.milestones.map(\.id) == b.milestones.map(\.id) && a.next == b.next
    }
}
