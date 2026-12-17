/// A clef fixes which pitch sits on the bottom staff line.
///
/// Staff positions count diatonic steps from the bottom line: 0 = bottom line, 1 = first space, …,
/// 8 = top line. Even positions are lines and odd positions are spaces, including outside the staff,
/// where even positions need ledger lines.
public enum Clef: String, CaseIterable, Codable, Sendable, Hashable {
    case treble
    case bass

    public static let bottomLinePosition = 0
    public static let topLinePosition = 8

    /// Bottom line: E4 for treble (G clef), G2 for bass (F clef).
    public var bottomLine: SpelledPitch {
        switch self {
        case .treble: SpelledPitch(.e, octave: 4)
        case .bass: SpelledPitch(.g, octave: 2)
        }
    }

    public var title: String {
        switch self {
        case .treble: "Treble"
        case .bass: "Bass"
        }
    }

    /// Staff position from the *spelled* pitch. Accidentals don't move a note: C♯4 and C4 share a position.
    public func staffPosition(of pitch: SpelledPitch) -> Int {
        pitch.diatonicIndex - bottomLine.diatonicIndex
    }

    /// The natural pitch at a staff position.
    public func pitch(atStaffPosition position: Int) -> SpelledPitch {
        bottomLine.natural(offsetBy: position)
    }

    /// Staff positions of the ledger lines needed for a note, ordered outward from the staff.
    /// For example, in treble C4 (position −2) gets [−2], B3 (−3) gets [−2], A3 (−4) gets [−2, −4].
    public func ledgerLines(for pitch: SpelledPitch) -> [Int] {
        Self.ledgerLines(forStaffPosition: staffPosition(of: pitch))
    }

    public static func ledgerLines(forStaffPosition position: Int) -> [Int] {
        if position < bottomLinePosition {
            Array(stride(from: bottomLinePosition - 2, through: position, by: -2))
        } else if position > topLinePosition {
            Array(stride(from: topLinePosition + 2, through: position, by: 2))
        } else {
            []
        }
    }
}
