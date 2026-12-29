/// Something a quiz asks for: a pitch to play, plus the key its stats are stored under.
public protocol QuizItem: Hashable, Sendable {
    /// The note to show as the answer (for chords and sequences: the first or lowest).
    var pitch: SpelledPitch { get }
    /// Key in `StatsBook.entries`, prefixed with the mode (`noteID:`, `geography:` …).
    var statsKey: String { get }
    /// What counts as the answer. Defaults to playing `pitch`.
    func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer
    /// The keys to show as the answer, for a single note or a chord. Defaults to `pitch`.
    var answerKeys: [Int] { get }
    /// How many notes the response time is spread over in the stats, so a phrase's time is comparable with a
    /// single note's (and isn't always over `NoteStats.maxResponseTime`). Defaults to 1.
    var timedNoteCount: Int { get }
    /// The mode it's practised in, for the history. Defaults to the one in `statsKey`.
    var historyMode: String { get }
    /// What goes into the stats for an answer. Defaults to the item itself, right or not.
    func results(played: [Int], tempo: TempoResult?, isCorrect: Bool) -> [(key: String, isCorrect: Bool)]
    /// The time kept in the stats for a right answer. Defaults to the response time per note.
    func statsTime(responseTime: Duration, onsets: [ContinuousClock.Instant]) -> Duration?
}

extension QuizItem {
    public var timedNoteCount: Int { 1 }
    public var historyMode: String { PracticeHistory.modeID(ofKey: statsKey) }
    public func results(played: [Int], tempo: TempoResult?, isCorrect: Bool) -> [(key: String, isCorrect: Bool)] { [(statsKey, isCorrect)] }
    public var answerKeys: [Int] { [pitch.midiNumber] }

    public func statsTime(responseTime: Duration, onsets: [ContinuousClock.Instant]) -> Duration? { responseTime / timedNoteCount }

    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer {
        .note(pitch.midiNumber, anyOctave: acceptAnyOctave)
    }
}

/// One thing to practise: a spelled pitch on a particular clef. Also the key for per-note stats, since
/// reading C4 in treble and C4 in bass are different skills.
public struct PracticeItem: Codable, Sendable, Hashable, Identifiable {
    public var pitch: SpelledPitch
    public var clef: Clef

    public init(pitch: SpelledPitch, clef: Clef) {
        self.pitch = pitch
        self.clef = clef
    }

    /// Stable identifier, e.g. "bass:C#3".
    public var id: String { "\(clef.rawValue):\(pitch.id)" }

    public var staffPosition: Int { clef.staffPosition(of: pitch) }

    public static let statsPrefix = "noteID:"

    /// e.g. `noteID:bass:C#3`.
    public var statsKey: String { Self.statsPrefix + id }
}

extension PracticeItem: QuizItem {}
