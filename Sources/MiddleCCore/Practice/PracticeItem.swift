/// Something a quiz asks for: a pitch to play, plus the key its stats are stored under.
public protocol QuizItem: Hashable, Sendable {
    var pitch: SpelledPitch { get }
    /// Key in `StatsBook.entries`. Must be unique across modes.
    var statsKey: String { get }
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

    /// Note Identification's keys predate other modes, so they carry no mode prefix.
    public var statsKey: String { id }
}

extension PracticeItem: QuizItem {}
