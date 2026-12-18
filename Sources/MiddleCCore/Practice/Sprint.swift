import Foundation

/// A timed sprint: as many correct answers as possible before the time runs out.
///
/// Pure bookkeeping with explicit instants, like `QuizSession`; the caller schedules the countdown, the end,
/// and what's on screen.
public struct Sprint: Sendable, Equatable {
    public static let defaultDuration: Duration = .seconds(60)
    /// "Get ready" time before the first note, to move from the Sprint button to the keyboard.
    public static let countdown: Duration = .seconds(3)
    /// Pauses between notes: just long enough to see the colour, and a real cost for a wrong guess.
    public static let delayAfterCorrect: Duration = .milliseconds(150)
    public static let delayAfterWrong: Duration = .seconds(1)

    /// Which configuration this sprint's best is kept under; see `PracticeSettings.sprintKey`.
    public let key: String
    public let startsAt: ContinuousClock.Instant
    public let duration: Duration
    public private(set) var correct = 0
    public private(set) var wrong = 0

    public init(key: String, startsAt: ContinuousClock.Instant, duration: Duration = Sprint.defaultDuration) {
        self.key = key
        self.startsAt = startsAt
        self.duration = duration
    }

    public var endsAt: ContinuousClock.Instant { startsAt + duration }

    public func hasStarted(at now: ContinuousClock.Instant) -> Bool { now >= startsAt }
    public func isOver(at now: ContinuousClock.Instant) -> Bool { now >= endsAt }

    /// Time left, from the full duration (during the countdown) down to zero.
    public func remaining(at now: ContinuousClock.Instant) -> Duration {
        max(.zero, min(duration, now.duration(to: endsAt)))
    }

    /// Counts an answer given within the sprint window; answers outside it are ignored.
    public mutating func record<Item>(_ attempt: Quiz<Item>.Attempt) {
        guard attempt.answeredAt >= startsAt, attempt.answeredAt < endsAt else { return }
        if attempt.isCorrect { correct += 1 } else { wrong += 1 }
    }

    public func result(at date: Date) -> SprintResult {
        SprintResult(correct: correct, wrong: wrong, date: date)
    }
}

/// A finished sprint, as stored for best scores.
public struct SprintResult: Codable, Sendable, Equatable {
    public var correct: Int
    public var wrong: Int
    public var date: Date

    public init(correct: Int, wrong: Int, date: Date) {
        self.correct = correct
        self.wrong = wrong
        self.date = date
    }

    /// More correct answers wins; on a tie, fewer mistakes.
    public func beats(_ other: SprintResult?) -> Bool {
        guard let other else { return correct > 0 }
        return correct > other.correct || (correct == other.correct && wrong < other.wrong)
    }

    public var accuracy: Double? {
        correct + wrong == 0 ? nil : Double(correct) / Double(correct + wrong)
    }
}

extension PracticeSettings {
    /// Sprint bests are only comparable on the same notes, so they're kept per configuration: staff, note set,
    /// accidentals (not for landmarks, which ignore them) and any-octave answers.
    public var sprintKey: String {
        let accidentals = noteSet == .landmarks ? "naturals" : (includeAccidentals ? "accidentals" : "naturals")
        return [clefSetting.rawValue, noteSet.rawValue, accidentals, acceptAnyOctave ? "anyOctave" : "exact"]
            .joined(separator: "/")
    }
}
