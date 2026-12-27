import Foundation

/// One stretch of a daily session, in one mode.
public struct DailyBlock: Codable, Sendable, Equatable {
    public var mode: String
    public var minutes: Int

    public init(mode: String, minutes: Int) {
        self.mode = mode
        self.minutes = minutes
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
        // Two to four minutes each: long enough to settle into, short enough to stay fresh.
        let count = min(modes.count, minutes <= 5 ? 2 : minutes <= 10 ? 3 : 4)
        guard count > 0 else { return [] }
        var left = modes.map { (mode: $0, weight: weight(of: $0, book: book, today: today, calendar: calendar)) }
        var picked: [String] = []
        while picked.count < count {
            var pick = Double.random(in: 0..<left.reduce(0) { $0 + $1.weight }, using: &rng)
            let index = left.firstIndex { pick -= $0.weight; return pick < 0 } ?? left.count - 1
            picked.append(left.remove(at: index).mode)
        }
        // Minutes that don't divide evenly go to the first blocks.
        return picked.enumerated().map { DailyBlock(mode: $1, minutes: minutes / count + ($0 < minutes % count ? 1 : 0)) }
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
