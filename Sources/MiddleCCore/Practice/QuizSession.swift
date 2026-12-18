/// Note Identification's quiz.
public typealias QuizSession = Quiz<PracticeItem>

/// The quiz as a pure state machine: present an item, take the first note-on as the answer, reveal.
/// Timing (the delay before the next note) and item selection belong to the caller, so this is fully
/// deterministic and testable with explicit timestamps.
public struct Quiz<Item: QuizItem>: Sendable {
    public struct Attempt: Sendable, Equatable {
        public let item: Item
        public let played: UInt8
        public let isCorrect: Bool
        /// From the note appearing to the key being pressed.
        public let responseTime: Duration
        public let answeredAt: ContinuousClock.Instant
    }

    public enum Phase: Sendable, Equatable {
        case idle
        case awaiting(Item, shownAt: ContinuousClock.Instant)
        case revealed(Attempt)
    }

    public private(set) var phase: Phase = .idle
    public private(set) var attempts: [Attempt] = []

    public init() {}

    /// The item on screen, whether waiting for an answer or showing feedback.
    public var currentItem: Item? {
        switch phase {
        case .idle: nil
        case .awaiting(let item, _): item
        case .revealed(let attempt): attempt.item
        }
    }

    public mutating func present(_ item: Item, at time: ContinuousClock.Instant = .now) {
        phase = .awaiting(item, shownAt: time)
    }

    /// Feeds an input event. Returns the attempt if this event answered the current item.
    ///
    /// Ignored: note-offs (tracked elsewhere, never answers), events while feedback is showing, and events
    /// stamped before the note appeared (a key still held from the previous note must not answer this one).
    /// Only the first note-on counts, so a chord or a fumbled neighbour key is judged by whichever landed first.
    public mutating func handle(_ event: NoteEvent, acceptAnyOctave: Bool) -> Attempt? {
        guard event.isNoteOn, case .awaiting(let item, let shownAt) = phase, event.timestamp >= shownAt else {
            return nil
        }
        let attempt = Attempt(
            item: item,
            played: event.midiNote,
            isCorrect: AnswerMatcher.isCorrect(played: event.midiNote, target: item.pitch, acceptAnyOctave: acceptAnyOctave),
            responseTime: shownAt.duration(to: event.timestamp),
            answeredAt: event.timestamp
        )
        attempts.append(attempt)
        phase = .revealed(attempt)
        return attempt
    }

    /// Clears the staff without touching the session's attempts (sprint countdown and results).
    public mutating func clear() {
        phase = .idle
    }

    /// Starts a fresh session: clears attempts and goes back to idle.
    public mutating func reset() {
        attempts.removeAll()
        phase = .idle
    }

    // MARK: Session statistics

    public var correctCount: Int { attempts.count { $0.isCorrect } }

    public var accuracy: Double? {
        attempts.isEmpty ? nil : Double(correctCount) / Double(attempts.count)
    }

    /// Mean response time of *correct* answers: how fast you recognise a note. Including wrong answers would
    /// reward fast guessing.
    public var averageCorrectResponseTime: Duration? {
        let times = attempts.filter(\.isCorrect).map(\.responseTime)
        guard !times.isEmpty else { return nil }
        return times.reduce(.zero, +) / times.count
    }
}
