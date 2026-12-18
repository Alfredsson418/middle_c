/// A kind of scale, as a template: for each degree, how many semitones and how many letters above the tonic.
/// Letters step once per degree, so every scale is spelled with each letter once (F major has B♭, not A♯).
/// Natural minor (and others) slot in as more cases.
public enum ScaleType: String, CaseIterable, Codable, Sendable {
    case major

    /// Semitones above the tonic for degrees 1–7.
    public var semitones: [Int] {
        switch self {
        case .major: [0, 2, 4, 5, 7, 9, 11]
        }
    }

    public var title: String {
        switch self {
        case .major: "major"
        }
    }

    /// "W W H W W W H": the steps between neighbouring degrees, up to the octave.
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

    /// Degrees 1–7, spelled. Nil-free for every tonic in `Scale.majorTonics`; other tonics may need double
    /// accidentals, which aren't modelled, so they're never offered.
    public var notes: [PitchName]? {
        var names: [PitchName] = []
        for (degree, semitones) in type.semitones.enumerated() {
            let letter = Letter(rawValue: (tonic.letter.rawValue + degree) % 7)!
            var offset = ((tonic.pitchClass + semitones - letter.semitone) % 12 + 12) % 12
            if offset > 6 { offset -= 12 }
            guard let accidental = Accidental(rawValue: offset) else { return nil }
            names.append(PitchName(letter: letter, accidental: accidental))
        }
        return names
    }

    /// "E♭ major".
    public var name: String { "\(tonic) \(type.title)" }

    /// Number of sharps (positive) or flats (negative) in the scale.
    public var accidentalCount: Int {
        (notes ?? []).reduce(0) { $0 + $1.accidental.offset }
    }

    /// The 15 major keys, ordered as practised: C, then outward around the circle of fifths, one sharp before
    /// one flat (G, F, D, B♭ …), ending with the enharmonic pairs (F♯/G♭, C♯/D♭, B/C♭ sit at 5–7).
    public static let majorTonics: [PitchName] = {
        let sharps: [PitchName] = ["G", "D", "A", "E", "B", "F#", "C#"].map { PitchName($0)! }
        let flats: [PitchName] = ["F", "Bb", "Eb", "Ab", "Db", "Gb", "Cb"].map { PitchName($0)! }
        return [PitchName("C")!] + zip(sharps, flats).flatMap { [$0, $1] }
    }()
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
/// (`scales:Eb-major`), and per degree (`scales:Eb-major:4`) when the scale is played in order, so a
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

    /// Degree 1–7.
    public static func degreeKey(_ scale: Scale, degree: Int) -> String {
        "\(statsKey(scale)):\(degree)"
    }

    /// Octave the scale is written and sounded in: from the tonic in octave 4.
    public static let octave = 4

    /// The written notes from the tonic up to its octave (8 pitches).
    public var pitches: [SpelledPitch] {
        let names = scale.notes ?? []
        let tonic = scale.tonic.pitch(octave: Self.octave)
        return names.enumerated().map { degree, name in
            let natural = tonic.natural(offsetBy: degree)
            return SpelledPitch(name.letter, name.accidental, octave: natural.octave)
        } + [scale.tonic.pitch(octave: Self.octave + 1)]
    }

    public var pitch: SpelledPitch { pitches[0] }

    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer {
        switch answerMode {
        case .ascending: .sequence(pitches.map(\.midiNumber), anyOctave: true)
        case .anyOrder: .pitchClasses(Set(pitches.map { (($0.midiNumber % 12) + 12) % 12 }))
        }
    }

    /// For an in-order answer: whether each degree 1–7 was played without a wrong note before it (the octave
    /// counts towards degree 1). Nil for any-order answers, where a wrong note can't be pinned to a degree.
    public func degreeResults(played: [Int]) -> [Bool]? {
        guard answerMode == .ascending else { return nil }
        let targets = pitches.map { (($0.midiNumber % 12) + 12) % 12 }
        var results = Array(repeating: true, count: 7)
        var position = 0
        for note in played where position < targets.count {
            if ((note % 12) + 12) % 12 == targets[position] {
                position += 1
            } else {
                results[position % 7] = false
            }
        }
        return results
    }
}

/// Scale Identification's settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct ScaleSettings: Codable, Sendable, Equatable {
    /// Keys with up to this many sharps or flats. Default 2: C, G, F, D, B♭.
    public var maxAccidentals = 2
    public var answerMode: ScaleAnswerMode = .ascending
    public var types: Set<ScaleType> = [.major]

    public static let accidentalChoices = 0...7

    public init() {}

    public var scales: [Scale] {
        ScaleType.allCases.filter(types.contains).flatMap { type in
            Scale.majorTonics.map { Scale(tonic: $0, type: type) }
                .filter { $0.notes != nil && abs($0.accidentalCount) <= maxAccidentals }
        }
    }

    public func candidates() -> [ScaleItem] {
        scales.map { ScaleItem(scale: $0, answerMode: answerMode) }
    }

    private enum CodingKeys: String, CodingKey { case maxAccidentals, answerMode, types }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = ScaleSettings()
        maxAccidentals = (try c.decodeIfPresent(Int.self, forKey: .maxAccidentals) ?? d.maxAccidentals)
            .clamped(to: Self.accidentalChoices)
        answerMode = (try? c.decodeIfPresent(ScaleAnswerMode.self, forKey: .answerMode)) ?? d.answerMode
        let types = (try? c.decodeIfPresent([String].self, forKey: .types))?.compactMap(ScaleType.init(rawValue:))
        self.types = types.flatMap { $0.isEmpty ? nil : Set($0) } ?? d.types
    }
}
