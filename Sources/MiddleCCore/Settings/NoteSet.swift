/// Which notes Note Identification draws from, on top of the clef choice.
///
/// - `all`: every note in the clef's range (with accidentals if they're on). The original behaviour.
/// - `growing`: the same notes, but only three at first, and one more as they're learnt (`SmallSteps`).
/// - `landmarks`: a fixed set of anchor notes per clef, read first and used to find the others by step.
///   Ignores the range and the accidentals setting: landmarks are naturals and the point is that they're fixed.
/// - `lines` / `spaces`: notes in range on lines (ledger lines included) or in spaces. Accidentals follow the
///   setting, since a sharp sits on its natural's line or space.
/// - `custom`: exactly the notes picked in the Statistics heatmap, for the clefs being practised.
public enum NoteSet: String, CaseIterable, Codable, Sendable {
    case all
    case growing
    case landmarks
    case lines
    case spaces
    case custom

    public var title: String {
        switch self {
        case .all: "All Notes"
        case .growing: "A Few at a Time"
        case .landmarks: "Landmarks"
        case .lines: "Lines Only"
        case .spaces: "Spaces Only"
        case .custom: "Custom Pick"
        }
    }

    /// Landmark notes per clef, low to high. Bass: low C (two ledger lines), the C in the second space, the
    /// F line (the clef's own line), middle C. Treble: middle C, the G line (the clef's own line), the C in the
    /// third space, high C (two ledger lines).
    public static func landmarks(for clef: Clef) -> [SpelledPitch] {
        switch clef {
        case .bass: [SpelledPitch(.c, octave: 2), SpelledPitch(.c, octave: 3), SpelledPitch(.f, octave: 3), .middleC]
        case .treble: [.middleC, SpelledPitch(.g, octave: 4), SpelledPitch(.c, octave: 5), SpelledPitch(.c, octave: 6)]
        }
    }
}

extension Clef {
    /// True for notes on a staff line or ledger line; false for notes in a space.
    public func isOnLine(_ pitch: SpelledPitch) -> Bool {
        staffPosition(of: pitch).isMultiple(of: 2)
    }
}
