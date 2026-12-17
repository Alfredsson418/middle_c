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
}
