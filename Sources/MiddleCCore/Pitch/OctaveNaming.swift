/// How octave numbers are displayed. Internally, octaves are always scientific (C4 = middle C = MIDI 60).
public enum OctaveNaming: String, CaseIterable, Codable, Sendable {
    /// Scientific pitch notation: middle C is C4.
    case scientific
    /// Yamaha / Logic Pro convention: middle C is C3.
    case yamaha

    /// Added to the scientific octave for display.
    public var displayOffset: Int {
        switch self {
        case .scientific: 0
        case .yamaha: -1
        }
    }

    public var title: String {
        switch self {
        case .scientific: "Scientific (middle C = C4)"
        case .yamaha: "Logic / Yamaha (middle C = C3)"
        }
    }
}
