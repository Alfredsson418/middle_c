/// A kind of scale, as a template: for each degree, how many semitones and how many letters above the tonic.
/// Seven-note scales step one letter per degree, so they use each letter once (F major has B♭, not A♯);
/// pentatonic scales skip letters, and the blues scale's ♭5 shares a letter with the 5th (C E♭ F G♭ G B♭).
public enum ScaleType: String, CaseIterable, Codable, Sendable {
    case major, naturalMinor, harmonicMinor
    /// The way up. On the way down it's usually natural minor.
    case melodicMinor
    case majorPentatonic, minorPentatonic, blues
    case dorian, phrygian, lydian, mixolydian

    /// Groups for menus and statistics.
    public enum Family: String, CaseIterable, Sendable {
        case majorMinor, pentatonicBlues, modes

        public var title: String {
            switch self {
            case .majorMinor: "Major and Minor"
            case .pentatonicBlues: "Pentatonic and Blues"
            case .modes: "Modes"
            }
        }

        public var types: [ScaleType] { ScaleType.allCases.filter { $0.family == self } }
    }

    public var family: Family {
        switch self {
        case .major, .naturalMinor, .harmonicMinor, .melodicMinor: .majorMinor
        case .majorPentatonic, .minorPentatonic, .blues: .pentatonicBlues
        case .dorian, .phrygian, .lydian, .mixolydian: .modes
        }
    }

    /// Semitones above the tonic, one per degree.
    public var semitones: [Int] {
        switch self {
        case .major: [0, 2, 4, 5, 7, 9, 11]
        case .naturalMinor: [0, 2, 3, 5, 7, 8, 10]
        case .harmonicMinor: [0, 2, 3, 5, 7, 8, 11]
        case .melodicMinor: [0, 2, 3, 5, 7, 9, 11]
        case .majorPentatonic: [0, 2, 4, 7, 9]
        case .minorPentatonic: [0, 3, 5, 7, 10]
        case .blues: [0, 3, 5, 6, 7, 10]
        case .dorian: [0, 2, 3, 5, 7, 9, 10]
        case .phrygian: [0, 1, 3, 5, 7, 8, 10]
        case .lydian: [0, 2, 4, 6, 7, 9, 11]
        case .mixolydian: [0, 2, 4, 5, 7, 9, 10]
        }
    }

    /// Letters above the tonic, one per degree.
    public var letterSteps: [Int] {
        switch self {
        case .majorPentatonic: [0, 1, 2, 4, 5]
        case .minorPentatonic: [0, 2, 3, 4, 6]
        case .blues: [0, 2, 3, 4, 4, 6]
        default: Array(0..<7)
        }
    }

    /// "major", "natural minor", "minor pentatonic", "dorian".
    public var title: String {
        switch self {
        case .major: "major"
        case .naturalMinor: "natural minor"
        case .harmonicMinor: "harmonic minor"
        case .melodicMinor: "melodic minor"
        case .majorPentatonic: "major pentatonic"
        case .minorPentatonic: "minor pentatonic"
        case .blues: "blues"
        case .dorian: "dorian"
        case .phrygian: "phrygian"
        case .lydian: "lydian"
        case .mixolydian: "mixolydian"
        }
    }

    /// Line-of-fifths position of the tonic that needs no sharps or flats (C major, A minor, D dorian …):
    /// tonics are ordered outward from here.
    var homeFifths: Int {
        switch self {
        case .major, .majorPentatonic: 0
        case .naturalMinor, .harmonicMinor, .melodicMinor, .minorPentatonic, .blues: 3
        case .dorian: 2
        case .phrygian: 4
        case .lydian: -1
        case .mixolydian: 1
        }
    }

    /// The steps between neighbouring degrees, up to the octave, in semitones: major is 2 2 1 2 2 2 1.
    public var stepPattern: [Int] {
        zip(semitones, semitones.dropFirst() + [12]).map { $1 - $0 }
    }
}

/// A scale on a tonic: its spelled notes.
public struct Scale: Hashable, Sendable {
    public let tonic: PitchName
    public let type: ScaleType

    public init(tonic: PitchName, type: ScaleType) {
        self.tonic = tonic
        self.type = type
    }

    /// The degrees, spelled. Nil when a note would need a double sharp or flat (not modelled); such scales are
    /// never offered (`tonics(for:)` leaves them out).
    public var notes: [PitchName]? {
        var names: [PitchName] = []
        for (semitones, letters) in zip(type.semitones, type.letterSteps) {
            let letter = Letter(rawValue: (tonic.letter.rawValue + letters) % 7)!
            var offset = ((tonic.pitchClass + semitones - letter.semitone) % 12 + 12) % 12
            if offset > 6 { offset -= 12 }
            guard let accidental = Accidental(rawValue: offset) else { return nil }
            names.append(PitchName(letter: letter, accidental: accidental))
        }
        return names
    }

    /// "E♭ major", "A minor pentatonic".
    public var name: String { "\(tonic) \(type.title)" }

    /// Number of sharps (positive) or flats (negative) among the scale's notes.
    public var accidentalCount: Int {
        (notes ?? []).reduce(0) { $0 + $1.accidental.offset }
    }

    /// Every tonic that spells this type with single accidentals and at most 7 of them, in practice order:
    /// fewest accidentals first, a sharp key before a flat one, then outward round the circle of fifths from the
    /// type's home key (C for major, A for minor; this orders pentatonic scales, where several have none). For
    /// major: C, G, F, D, B♭ … F♯, G♭, C♯, C♭. E♯, B♯ and F♭ never start a scale.
    public static func tonics(for type: ScaleType) -> [PitchName] {
        let all = Letter.allCases.flatMap { letter in Accidental.allCases.map { PitchName(letter: letter, accidental: $0) } }
            .filter { !["E#", "B#", "Fb"].contains($0.ascii) }
        let valid = all.map { Scale(tonic: $0, type: type) }.filter { $0.notes != nil && abs($0.accidentalCount) <= 7 }
        let home = type.homeFifths
        func key(_ scale: Scale) -> (Int, Int, Int, Int) {
            let distance = scale.tonic.fifths - home
            return (abs(scale.accidentalCount), scale.accidentalCount < 0 ? 1 : 0, abs(distance), distance < 0 ? 1 : 0)
        }
        return valid.sorted { key($0) < key($1) }.map(\.tonic)
    }

    /// The 15 major keys, in practice order.
    public static let majorTonics: [PitchName] = tonics(for: .major)
}

extension PitchName {
    /// "Eb", "F#", "C".
    public init?(_ text: String) {
        guard let first = text.first, let letter = Letter(name: first) else { return nil }
        let rest = text.dropFirst()
        let accidental: Accidental
        switch rest {
        case "": accidental = .natural
        case "#", "♯": accidental = .sharp
        case "b", "♭": accidental = .flat
        default: return nil
        }
        self.init(letter: letter, accidental: accidental)
    }

    public var pitchClass: Int { ((letter.semitone + accidental.offset) % 12 + 12) % 12 }

    /// Position on the line of fifths: C 0, G 1, D 2 … F −1, B♭ −2; a sharp adds 7, a flat subtracts 7.
    public var fifths: Int {
        let natural: [Letter: Int] = [.f: -1, .c: 0, .g: 1, .d: 2, .a: 3, .e: 4, .b: 5]
        return natural[letter]! + 7 * accidental.offset
    }

    /// "Eb", for stats keys.
    public var ascii: String { "\(letter.name)\(accidental.ascii)" }

    /// The pitch in a given octave (scientific numbering, by letter: C♭4 sounds as B3).
    public func pitch(octave: Int) -> SpelledPitch { SpelledPitch(letter, accidental, octave: octave) }
}

/// How a scale is answered.
public enum ScaleAnswerMode: String, CaseIterable, Codable, Sendable {
    /// Tonic up to the tonic an octave higher, in order (in any octave).
    case ascending
    /// Each note once, in any order and octave.
    case anyOrder

    public var title: String {
        switch self {
        case .ascending: "Up an Octave"
        case .anyOrder: "Any Order"
        }
    }
}

/// Scale Identification: the app names a scale and you play its notes. Stats are keyed per scale
/// (`scales:Eb-major`, `scales:A-minorPentatonic`), and per degree (`scales:Eb-major:4`) when the scale is played in order, so a
/// forgotten A♭ shows up as exactly that.
public struct ScaleItem: QuizItem {
    public var scale: Scale
    public var answerMode: ScaleAnswerMode

    public init(scale: Scale, answerMode: ScaleAnswerMode) {
        self.scale = scale
        self.answerMode = answerMode
    }

    public static let statsPrefix = "scales:"

    public var statsKey: String { Self.statsKey(scale) }

    public static func statsKey(_ scale: Scale) -> String {
        "\(statsPrefix)\(scale.tonic.ascii)-\(scale.type.rawValue)"
    }

    /// Degree from 1.
    public static func degreeKey(_ scale: Scale, degree: Int) -> String {
        "\(statsKey(scale)):\(degree)"
    }

    /// Octave the scale is written and sounded in: from the tonic in octave 4.
    public static let octave = 4

    /// The written notes from the tonic up to its octave (degrees plus the top tonic).
    public var pitches: [SpelledPitch] {
        let names = scale.notes ?? []
        let tonic = scale.tonic.pitch(octave: Self.octave)
        return zip(names, scale.type.letterSteps).map { name, letters in
            let natural = tonic.natural(offsetBy: letters)
            return SpelledPitch(name.letter, name.accidental, octave: natural.octave)
        } + [scale.tonic.pitch(octave: Self.octave + 1)]
    }

    /// Number of degrees (7, or 5 or 6 for pentatonic and blues).
    public var degreeCount: Int { scale.type.semitones.count }

    public var pitch: SpelledPitch { pitches[0] }

    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer {
        switch answerMode {
        case .ascending: .sequence(pitches.map(\.midiNumber), anyOctave: true)
        case .anyOrder: .pitchClasses(Set(pitches.map { (($0.midiNumber % 12) + 12) % 12 }))
        }
    }

    /// Played with the beat: whether each degree was right and on time, both tonics counting towards degree 1.
    public func degreeResults(_ tempo: TempoResult) -> [Bool] {
        var results = Array(repeating: true, count: degreeCount)
        for (index, mark) in tempo.marks.enumerated() where mark != .right { results[index % degreeCount] = false }
        return results
    }

    /// For an in-order answer: whether each degree was played without a wrong note before it (the octave
    /// counts towards degree 1). Nil for any-order answers, where a wrong note can't be pinned to a degree.
    public func degreeResults(played: [Int]) -> [Bool]? {
        guard answerMode == .ascending else { return nil }
        let targets = pitches.map { (($0.midiNumber % 12) + 12) % 12 }
        var results = Array(repeating: true, count: degreeCount)
        var position = 0
        for note in played where position < targets.count {
            if ((note % 12) + 12) % 12 == targets[position] {
                position += 1
            } else {
                results[position % degreeCount] = false
            }
        }
        return results
    }
}

/// Scale Identification's settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct ScaleSettings: Codable, Sendable, Equatable {
    /// Scales with up to this many sharps or flats in their notes. Default 2: for major, C, G, F, D, B♭.
    public var maxAccidentals = 2
    public var answerMode: ScaleAnswerMode = .ascending
    public var types: Set<ScaleType> = [.major]
    /// Only for scales played in order.
    public var tempo = TempoSettings()

    public static let accidentalChoices = 0...7

    public init() {}

    /// Scales of the chosen types whose notes have at most `maxAccidentals` sharps or flats.
    public var scales: [Scale] {
        ScaleType.allCases.filter(types.contains).flatMap { type in
            Scale.tonics(for: type).map { Scale(tonic: $0, type: type) }
                .filter { abs($0.accidentalCount) <= maxAccidentals }
        }
    }

    public func candidates() -> [ScaleItem] {
        scales.map { ScaleItem(scale: $0, answerMode: answerMode) }
    }

    private enum CodingKeys: String, CodingKey { case maxAccidentals, answerMode, types, tempo }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = ScaleSettings()
        maxAccidentals = (try c.decodeIfPresent(Int.self, forKey: .maxAccidentals) ?? d.maxAccidentals)
            .clamped(to: Self.accidentalChoices)
        answerMode = (try? c.decodeIfPresent(ScaleAnswerMode.self, forKey: .answerMode)) ?? d.answerMode
        let types = (try? c.decodeIfPresent([String].self, forKey: .types))?.compactMap(ScaleType.init(rawValue:))
        self.types = types.flatMap { $0.isEmpty ? nil : Set($0) } ?? d.types
        tempo = (try? c.decodeIfPresent(TempoSettings.self, forKey: .tempo)) ?? d.tempo
    }
}
