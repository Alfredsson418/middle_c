/// Note Identification's quiz.
public typealias QuizSession = Quiz<PracticeItem>

/// The quiz as a pure state machine: present an item, judge the answer with an `AnswerJudge` built from the
/// item's `ExpectedAnswer`, reveal. Timing (the delay before the next item) and selection belong to the caller,
/// so this is fully deterministic and testable with explicit timestamps.
///
/// Guarantees, whatever the expectation: input while feedback is showing is ignored, and so is anything
/// stamped before the item appeared (a key still held from the previous item can't answer this one).
public struct Quiz<Item: QuizItem>: Sendable {
    public struct Attempt: Sendable, Equatable {
        public let item: Item
        /// The first key played (the whole answer, for single-note items).
        public let played: UInt8
        /// Every key played, in order.
        public let playedNotes: [UInt8]
        /// When each of them went down; empty when judged with the beat.
        public let onsets: [ContinuousClock.Instant]
        public let isCorrect: Bool
        /// Wrong notes within a sequence or set answer.
        public let mistakes: Int
        /// From the item appearing to the answer being complete.
        public let responseTime: Duration
        public let answeredAt: ContinuousClock.Instant
        /// How each note went, when it was played with the beat.
        public let tempo: TempoResult?

        public init(item: Item, played: UInt8, playedNotes: [UInt8]? = nil, onsets: [ContinuousClock.Instant] = [], isCorrect: Bool, mistakes: Int = 0,
                    responseTime: Duration, answeredAt: ContinuousClock.Instant, tempo: TempoResult? = nil) {
            self.item = item
            self.played = played
            self.playedNotes = playedNotes ?? [played]
            self.onsets = onsets
            self.isCorrect = isCorrect
            self.mistakes = mistakes
            self.responseTime = responseTime
            self.answeredAt = answeredAt
            self.tempo = tempo
        }
    }

    public enum Phase: Sendable, Equatable {
        case idle
        case awaiting(Item, shownAt: ContinuousClock.Instant)
        case revealed(Attempt)
    }

    public private(set) var phase: Phase = .idle
    public private(set) var attempts: [Attempt] = []
    /// The answer in progress, from the first note of it; nil before then.
    public private(set) var judge: AnswerJudge?
    /// When the notes of the answer in progress went down.
    private var onsets: [ContinuousClock.Instant] = []
    /// The latest step of a sequence or set answer, for per-note feedback.
    public private(set) var lastStep: (note: Int, correct: Bool)?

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
        judge = nil
        lastStep = nil
    }

    /// Feeds an input event. Returns the attempt once this event completes the answer.
    public mutating func handle(_ event: NoteEvent, acceptAnyOctave: Bool) -> Attempt? {
        guard case .awaiting(let item, let shownAt) = phase, event.timestamp >= shownAt else { return nil }
        let note = Int(event.midiNote)
        let outcome: AnswerJudge.Outcome
        if event.isNoteOn {
            if judge == nil { onsets = [] }
            var judge = judge ?? AnswerJudge(item.expectation(acceptAnyOctave: acceptAnyOctave))
            onsets.append(event.timestamp)
            outcome = judge.handle(noteOn: note)
            self.judge = judge
        } else {
            // Releases only matter once an answer has started (chords are judged on release).
            guard var judge else { return nil }
            outcome = judge.handle(noteOff: note)
            self.judge = judge
        }
        switch outcome {
        case .pending:
            return nil
        case .step(let note, let correct):
            lastStep = (note, correct)
            return nil
        case .finished(let correct):
            let judge = self.judge!
            let notes = judge.played.compactMap(UInt8.init(exactly:))
            let attempt = Attempt(item: item, played: notes.first ?? event.midiNote, playedNotes: notes, onsets: onsets,
                                  isCorrect: correct, mistakes: judge.mistakes,
                                  responseTime: shownAt.duration(to: event.timestamp), answeredAt: event.timestamp)
            attempts.append(attempt)
            phase = .revealed(attempt)
            return attempt
        }
    }

    /// An answer judged elsewhere: played with the beat.
    public mutating func reveal(_ attempt: Attempt) {
        judge = nil
        lastStep = nil
        attempts.append(attempt)
        phase = .revealed(attempt)
    }

    /// Starts a fresh session: clears attempts and goes back to idle.
    public mutating func reset() {
        attempts.removeAll()
        phase = .idle
        judge = nil
        lastStep = nil
    }

    /// Clears the staff without touching the session's attempts (sprint countdown and results).
    public mutating func clear() {
        phase = .idle
        judge = nil
        lastStep = nil
    }

    // MARK: Session statistics

    public var correctCount: Int { attempts.count { $0.isCorrect } }

    public var accuracy: Double? {
        attempts.isEmpty ? nil : Double(correctCount) / Double(attempts.count)
    }

    /// Mean response time of *correct* answers: how fast you recognise an item. Including wrong answers would
    /// reward fast guessing. Per note for items whose stats are (`QuizItem.timedNoteCount`).
    public var averageCorrectResponseTime: Duration? {
        let times = attempts.filter(\.isCorrect).map { $0.responseTime / $0.item.timedNoteCount }
        guard !times.isEmpty else { return nil }
        return times.reduce(.zero, +) / times.count
    }
}
