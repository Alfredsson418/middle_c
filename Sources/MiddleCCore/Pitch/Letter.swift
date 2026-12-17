/// A note letter. `rawValue` is the diatonic index within an octave (C = 0 … B = 6).
public enum Letter: Int, CaseIterable, Codable, Sendable, Hashable, Comparable {
    case c, d, e, f, g, a, b

    /// Semitones above C for the natural note.
    public var semitone: Int {
        switch self {
        case .c: 0
        case .d: 2
        case .e: 4
        case .f: 5
        case .g: 7
        case .a: 9
        case .b: 11
        }
    }

    public var name: String {
        switch self {
        case .c: "C"
        case .d: "D"
        case .e: "E"
        case .f: "F"
        case .g: "G"
        case .a: "A"
        case .b: "B"
        }
    }

    public init?(name: Character) {
        guard let letter = Letter.allCases.first(where: { $0.name == name.uppercased() }) else { return nil }
        self = letter
    }

    public static func < (lhs: Letter, rhs: Letter) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Only single accidentals: double sharps and flats aren't useful for a beginner reading single notes.
public enum Accidental: Int, CaseIterable, Codable, Sendable, Hashable {
    case flat = -1
    case natural = 0
    case sharp = 1

    /// Semitone adjustment.
    public var offset: Int { rawValue }

    /// Display symbol. Empty for natural: notes are shown without a natural sign.
    public var symbol: String {
        switch self {
        case .flat: "♭"
        case .natural: ""
        case .sharp: "♯"
        }
    }

    /// ASCII form for stable identifiers (stats keys, logs).
    public var ascii: String {
        switch self {
        case .flat: "b"
        case .natural: ""
        case .sharp: "#"
        }
    }
}
