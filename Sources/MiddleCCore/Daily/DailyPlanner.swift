import Foundation

/// One stretch of a daily session, in one mode.
public struct DailyBlock: Codable, Sendable, Equatable {
    public var mode: String
    public var minutes: Int
    /// A learning path's stage, whose setup is used instead of the player's settings.
    public var stage: String?
    /// Set when it's a lesson of that stage, not practice.
    public var lesson: String?
    /// In a warm-up: the stats keys of what may come up.
    public var items: Set<String>?

    public init(mode: String, minutes: Int, stage: String? = nil, lesson: String? = nil, items: Set<String>? = nil) {
        self.mode = mode
        self.minutes = minutes
        self.stage = stage
        self.lesson = lesson
        self.items = items
    }
}

/// Puts a daily session together: a few modes, picked by how weak they are and how long ago they were practised.
public struct DailyPlanner: Sendable {
    public static let sessionMinutes = [5, 10, 15]
    /// After this many days without practice a mode counts as fully stale.
    static let staleAfterDays = 7.0
    /// Even a mode that's mastered and fresh comes up now and then.
    static let floor = 0.1

    public init() {}

    /// Blocks for a session, in the order to practise them. Fewer and longer ones when only a few modes are included;
    /// empty without any.
    public func plan(minutes: Int, modes: [String], book: StatsBook, today: Date, calendar: Calendar,
                     using rng: inout some RandomNumberGenerator) -> [DailyBlock] {
        let modes = Self.leavingOutUnstarted(modes, book: book)
        let picked = pick(count(minutes: minutes), from: modes, book: book, today: today, calendar: calendar, using: &rng)
        return Self.share(minutes, among: picked.map { DailyBlock(mode: $0, minutes: 0) })
    }

    /// Modes that a session doesn't suggest to anyone who hasn't opened them. First Tunes is for beginners, who get to it on the
    /// learning path, Chord Backing takes knowing some
    /// chords, Loud and Soft a keyboard that senses touch, Legato and Pedal often a pedal, and Endless is something to choose for yourself.
    static let waitToBeOpened: Set<String> = [TuneItem.mode, BackingItem.mode, DynamicsItem.mode, ConnectionItem.mode, OrnamentItem.mode, CrossRhythmItem.mode, EndlessSettings.mode]

    static func leavingOutUnstarted(_ modes: [String], book: StatsBook) -> [String] {
        let others = modes.filter { !waitToBeOpened.contains($0) || book.history.lastDay(ofMode: $0) != nil }
        return others.isEmpty ? modes : others
    }

    /// Two to four minutes each: long enough to settle into, short enough to stay fresh.
    func count(minutes: Int) -> Int { minutes <= 5 ? 2 : minutes <= 10 ? 3 : 4 }

    /// Different modes at random, by weight.
    func pick(_ count: Int, from modes: [String], book: StatsBook, today: Date, calendar: Calendar,
              using rng: inout some RandomNumberGenerator) -> [String] {
        var left = modes.map { (mode: $0, weight: weight(of: $0, book: book, today: today, calendar: calendar)) }
        var picked: [String] = []
        while picked.count < min(count, modes.count) {
            var pick = Double.random(in: 0..<left.reduce(0) { $0 + $1.weight }, using: &rng)
            let index = left.firstIndex { pick -= $0.weight; return pick < 0 } ?? left.count - 1
            picked.append(left.remove(at: index).mode)
        }
        return picked
    }

    /// Minutes that don't divide evenly go to the first blocks.
    static func share(_ minutes: Int, among blocks: [DailyBlock]) -> [DailyBlock] {
        var blocks = blocks
        for index in blocks.indices { blocks[index].minutes = minutes / blocks.count + (index < minutes % blocks.count ? 1 : 0) }
        return blocks
    }

    /// Weakness (what's missed, 0…1) plus staleness (0 today … 1 after a week), and a floor.
    func weight(of mode: String, book: StatsBook, today: Date, calendar: Calendar) -> Double {
        let stats = book.entries.filter { PracticeHistory.modeID(ofKey: $0.key) == mode }.values
        let weakness = stats.isEmpty ? 0.5 : 1 - stats.reduce(0) { $0 + $1.smoothedAccuracy } / Double(stats.count)
        let last = book.history.lastDay(ofMode: mode)
        let days = (0...Int(Self.staleAfterDays)).first { back in
            last.map { $0 >= PracticeDay(calendar.date(byAdding: .day, value: -back, to: today)!, calendar: calendar) } ?? false
        }
        return Self.floor + weakness + Double(days ?? Int(Self.staleAfterDays)) / Self.staleAfterDays
    }
}
