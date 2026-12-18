/// Names what's being played: a single note, an interval, or a chord (with inversion / slash bass).
///
/// Works on pitch classes, so doublings and octave spread don't matter; the lowest note is the bass.
/// Every root present is tried against a table of chord templates. Candidates are ranked so the usual
/// reading wins: an exact match beats one with an omitted fifth, a root in the bass beats an inversion or slash
/// chord, and simpler chords beat extended ones. Other matches are kept as alternatives (C6 is also Am7/C).
public enum ChordAnalyzer {
    public static func analyze(_ notes: Set<UInt8>) -> HarmonyAnalysis {
        let sorted = notes.sorted()
        guard let bass = sorted.first else { return .silence }
        let pitchClasses = Set(sorted.map { Int($0) % 12 })

        if sorted.count == 1 { return .note(SpelledPitch(midi: Int(bass))) }
        if pitchClasses.count == 1 { return .octaves(PitchName.forRoot(Int(bass) % 12, minorish: false)) }
        if pitchClasses.count == 2, let top = sorted.last(where: { $0 % 12 != bass % 12 }) {
            return .interval(Interval(lower: Int(bass), upper: Int(top)))
        }

        var candidates: [Chord] = []
        for root in pitchClasses {
            let intervals = Set(pitchClasses.map { ($0 - root + 12) % 12 })
            for (rank, template) in ChordTemplate.all.enumerated() {
                let exact = template.intervals == intervals
                let withoutFifth = template.fifthOptional && template.intervals.subtracting([7]) == intervals
                guard exact || withoutFifth else { continue }
                candidates.append(Chord(root: root, template: template, bass: Int(bass) % 12,
                                        omitsFifth: !exact, rank: rank))
            }
        }
        candidates.sort { $0.score < $1.score }
        guard let best = candidates.first else { return .unknown(sorted.map { SpelledPitch(midi: Int($0)) }) }
        return .chord(best, alternatives: Array(candidates.dropFirst().prefix(2)))
    }
}

public enum HarmonyAnalysis: Sendable, Equatable {
    case silence
    case note(SpelledPitch)
    /// The same pitch class in several octaves.
    case octaves(PitchName)
    case interval(Interval)
    case chord(Chord, alternatives: [Chord])
    /// Three or more pitch classes that don't form a known chord (e.g. a cluster).
    case unknown([SpelledPitch])
}

/// A letter + accidental without octave, e.g. B♭.
public struct PitchName: Sendable, Hashable, CustomStringConvertible {
    public let letter: Letter
    public let accidental: Accidental

    public init(letter: Letter, accidental: Accidental = .natural) {
        self.letter = letter
        self.accidental = accidental
    }

    public var description: String { "\(letter.name)\(accidental.symbol)" }

    /// Conventional root spelling: flats for major-type chords (D♭, E♭, A♭, B♭) but sharps where minor chords
    /// usually are (C♯m, F♯m, G♯m). F♯ either way.
    public static func forRoot(_ pitchClass: Int, minorish: Bool) -> PitchName {
        let names: [(Letter, Accidental)] = minorish
            ? [(.c, .natural), (.c, .sharp), (.d, .natural), (.e, .flat), (.e, .natural), (.f, .natural),
               (.f, .sharp), (.g, .natural), (.g, .sharp), (.a, .natural), (.b, .flat), (.b, .natural)]
            : [(.c, .natural), (.d, .flat), (.d, .natural), (.e, .flat), (.e, .natural), (.f, .natural),
               (.f, .sharp), (.g, .natural), (.a, .flat), (.a, .natural), (.b, .flat), (.b, .natural)]
        let (letter, accidental) = names[((pitchClass % 12) + 12) % 12]
        return PitchName(letter: letter, accidental: accidental)
    }

    /// Spells a pitch class a given number of letters above this one, e.g. the third of C♯ is E (not F♭).
    /// Falls back to the plain spelling if that would need a double accidental.
    func spell(pitchClass: Int, lettersAbove steps: Int) -> PitchName {
        let letter = Letter(rawValue: (letter.rawValue + steps) % 7)!
        var offset = ((pitchClass - letter.semitone) % 12 + 12) % 12
        if offset > 6 { offset -= 12 }
        guard let accidental = Accidental(rawValue: offset) else {
            return PitchName.forRoot(pitchClass, minorish: false)
        }
        return PitchName(letter: letter, accidental: accidental)
    }
}

public struct Interval: Sendable, Equatable {
    public let lower: SpelledPitch
    public let upper: SpelledPitch
    public let semitones: Int

    init(lower: Int, upper: Int) {
        self.semitones = upper - lower
        self.lower = SpelledPitch(midi: lower)
        self.upper = SpelledPitch(midi: upper)
    }

    private static let names = ["unison", "minor second", "major second", "minor third", "major third",
                                "perfect fourth", "tritone", "perfect fifth", "minor sixth", "major sixth",
                                "minor seventh", "major seventh"]

    /// "major third", or "perfect fifth + octave" for compound intervals.
    public var name: String {
        let simple = Self.names[semitones % 12]
        switch semitones / 12 {
        case 0: return simple
        case 1: return "\(simple) + octave"
        case let n: return "\(simple) + \(n) octaves"
        }
    }
}

public struct Chord: Sendable, Equatable {
    public let rootPitchClass: Int
    public let template: ChordTemplate
    public let bassPitchClass: Int
    public let omitsFifth: Bool
    let rank: Int

    init(root: Int, template: ChordTemplate, bass: Int, omitsFifth: Bool, rank: Int) {
        self.rootPitchClass = root
        self.template = template
        self.bassPitchClass = bass
        self.omitsFifth = omitsFifth
        self.rank = rank
    }

    /// Lower is better: exact before omitted fifth, root position before inversions/slash, then table order.
    var score: Int {
        (omitsFifth ? 100 : 0) + (bassPitchClass == rootPitchClass ? 0 : 40) + rank
    }

    public var root: PitchName { PitchName.forRoot(rootPitchClass, minorish: template.isMinorish) }

    /// Chord tones spelled from the root, in template order (root, third, fifth, …).
    public var tones: [PitchName] {
        template.tones
            .filter { !(omitsFifth && $0.semitones == 7) }
            .map { root.spell(pitchClass: rootPitchClass + $0.semitones, lettersAbove: $0.letters) }
    }

    public var bass: PitchName {
        let interval = ((bassPitchClass - rootPitchClass) % 12 + 12) % 12
        return tones.first { ($0.letter.semitone + $0.accidental.offset - rootPitchClass + 24) % 12 == interval }
            ?? PitchName.forRoot(bassPitchClass, minorish: false)
    }

    /// Lead-sheet symbol, e.g. "Cmaj7", "F♯m", "C/E".
    public var symbol: String {
        let base = "\(root)\(template.symbol)"
        return bassPitchClass == rootPitchClass ? base : "\(base)/\(bass)"
    }

    /// Spoken name, e.g. "C major seventh".
    public var name: String { "\(root) \(template.name)" }

    /// "Root position", "First inversion", … for chords whose bass is a chord tone; nil for slash chords
    /// over a non-standard bass.
    public var inversion: String? {
        let interval = ((bassPitchClass - rootPitchClass) % 12 + 12) % 12
        guard let index = template.tones.firstIndex(where: { $0.semitones == interval }) else { return nil }
        return ["Root position", "First inversion", "Second inversion", "Third inversion"][safe: index]
    }
}

/// A chord type: semitones above the root, and how many letters above the root each tone is spelled.
public struct ChordTemplate: Sendable, Equatable {
    public struct Tone: Sendable, Equatable {
        public let semitones: Int
        public let letters: Int
    }

    public let symbol: String
    public let name: String
    public let tones: [Tone]
    /// Sevenths and up are often played without the fifth.
    public let fifthOptional: Bool

    public var intervals: Set<Int> { Set(tones.map(\.semitones)) }
    var isMinorish: Bool { tones.contains { $0.semitones == 3 && $0.letters == 2 } }

    init(_ symbol: String, _ name: String, _ tones: [(Int, Int)], fifthOptional: Bool = false) {
        self.symbol = symbol
        self.name = name
        self.tones = tones.map { Tone(semitones: $0.0, letters: $0.1) }
        self.fifthOptional = fifthOptional
    }

    /// In order of preference when several match: triads, then sixths/sevenths, then extensions.
    public static let all: [ChordTemplate] = [
        ChordTemplate("", "major", [(0, 0), (4, 2), (7, 4)]),
        ChordTemplate("m", "minor", [(0, 0), (3, 2), (7, 4)]),
        ChordTemplate("°", "diminished", [(0, 0), (3, 2), (6, 4)]),
        ChordTemplate("+", "augmented", [(0, 0), (4, 2), (8, 4)]),
        ChordTemplate("sus4", "suspended fourth", [(0, 0), (5, 3), (7, 4)]),
        ChordTemplate("sus2", "suspended second", [(0, 0), (2, 1), (7, 4)]),
        ChordTemplate("7", "dominant seventh", [(0, 0), (4, 2), (7, 4), (10, 6)], fifthOptional: true),
        ChordTemplate("maj7", "major seventh", [(0, 0), (4, 2), (7, 4), (11, 6)], fifthOptional: true),
        ChordTemplate("m7", "minor seventh", [(0, 0), (3, 2), (7, 4), (10, 6)], fifthOptional: true),
        ChordTemplate("6", "major sixth", [(0, 0), (4, 2), (7, 4), (9, 5)]),
        ChordTemplate("m6", "minor sixth", [(0, 0), (3, 2), (7, 4), (9, 5)]),
        ChordTemplate("m7♭5", "half-diminished seventh", [(0, 0), (3, 2), (6, 4), (10, 6)]),
        ChordTemplate("°7", "diminished seventh", [(0, 0), (3, 2), (6, 4), (9, 6)]),
        ChordTemplate("m(maj7)", "minor major seventh", [(0, 0), (3, 2), (7, 4), (11, 6)], fifthOptional: true),
        ChordTemplate("+7", "augmented seventh", [(0, 0), (4, 2), (8, 4), (10, 6)]),
        ChordTemplate("7sus4", "dominant seventh suspended fourth", [(0, 0), (5, 3), (7, 4), (10, 6)]),
        ChordTemplate("add9", "added ninth", [(0, 0), (2, 1), (4, 2), (7, 4)]),
        ChordTemplate("m(add9)", "minor added ninth", [(0, 0), (2, 1), (3, 2), (7, 4)]),
        ChordTemplate("9", "dominant ninth", [(0, 0), (2, 1), (4, 2), (7, 4), (10, 6)], fifthOptional: true),
        ChordTemplate("maj9", "major ninth", [(0, 0), (2, 1), (4, 2), (7, 4), (11, 6)], fifthOptional: true),
        ChordTemplate("m9", "minor ninth", [(0, 0), (2, 1), (3, 2), (7, 4), (10, 6)], fifthOptional: true),
        ChordTemplate("6/9", "six-nine", [(0, 0), (2, 1), (4, 2), (7, 4), (9, 5)]),
    ]
}

/// Keeps the last chord on screen after release, instead of letting it decay note by note as keys come up.
/// Shows what's held; when everything is released, shows the fullest set from the moment just finished.
public struct HeldNotesMemory: Sendable, Equatable {
    public private(set) var held: Set<UInt8> = []
    private var peak: Set<UInt8> = []

    public init() {}

    /// The notes to analyse and whether they're still held.
    public var display: (notes: Set<UInt8>, isHeld: Bool) {
        held.isEmpty ? (peak, false) : (held, true)
    }

    public mutating func update(_ notes: Set<UInt8>) {
        if held.isEmpty && !notes.isEmpty {
            peak = notes                      // a new gesture starts
        } else if notes.count >= peak.count || !notes.isSubset(of: peak) {
            if !notes.isEmpty { peak = notes } // grew, or moved to a different chord without letting go
        }
        held = notes
    }
}

extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
