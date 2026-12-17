import Foundation

/// Lifetime stats for one `PracticeItem` (spelled pitch + clef).
public struct NoteStats: Codable, Sendable, Equatable {
    public var attempts = 0
    public var correct = 0
    /// Exponentially weighted average response time of correct answers, in seconds; nil until the first
    /// correct answer. Recent answers count most, so it tracks improvement instead of the lifetime average.
    public var averageResponseTime: Double?
    public var lastSeen: Date?

    /// Weight of the newest sample. 0.3 means roughly the last 5–6 answers dominate.
    public static let smoothing = 0.3
    /// Samples are capped, so one answer after a coffee break doesn't wreck the average.
    public static let maxResponseTime = 10.0

    public init() {}

    public mutating func record(isCorrect: Bool, responseTime: Duration, at date: Date) {
        attempts += 1
        lastSeen = date
        guard isCorrect else { return }
        correct += 1
        let sample = min(responseTime.seconds, Self.maxResponseTime)
        averageResponseTime = averageResponseTime.map { $0 + Self.smoothing * (sample - $0) } ?? sample
    }

    /// Accuracy with Laplace smoothing, (correct + 1) / (attempts + 2): an unseen note counts as 50%, and one
    /// lucky or unlucky answer can't swing it to 100% or 0%.
    public var smoothedAccuracy: Double {
        Double(correct + 1) / Double(attempts + 2)
    }

    /// Raw accuracy, for display. nil before the first attempt.
    public var accuracy: Double? {
        attempts == 0 ? nil : Double(correct) / Double(attempts)
    }
}

/// All stats, keyed by `PracticeItem.id`. This is the file format, so it carries a version for migrations.
public struct StatsBook: Codable, Sendable, Equatable {
    public static let currentVersion = 1

    public var version = StatsBook.currentVersion
    public var entries: [String: NoteStats] = [:]

    public init() {}

    public subscript(item: PracticeItem) -> NoteStats? {
        entries[item.id]
    }

    public mutating func record(_ item: PracticeItem, isCorrect: Bool, responseTime: Duration, at date: Date) {
        entries[item.id, default: NoteStats()].record(isCorrect: isCorrect, responseTime: responseTime, at: date)
    }
}

extension Duration {
    /// Seconds as a Double (`Duration` has no direct accessor).
    public var seconds: Double {
        let (s, attoseconds) = components
        return Double(s) + Double(attoseconds) / 1e18
    }
}
