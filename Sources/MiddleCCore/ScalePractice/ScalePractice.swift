/// Scale Practice: a named, written scale played up (and down) in one go, for the fingers rather than the memory.
/// Stats are keyed per scale (`scalePractice:Eb-major`), whatever the number of octaves; the time kept is the unevenness.
public struct ScaleRunItem: QuizItem {
    public var scale: Scale
    public var octaves: Int
    /// Up and back down, or only up.
    public var goesDown: Bool

    public init(scale: Scale, octaves: Int = 1, goesDown: Bool = true) {
        self.scale = scale
        self.octaves = octaves
        self.goesDown = goesDown
    }

    public static let statsPrefix = "scalePractice:"
    public static let mode = "scalePractice"

    public var statsKey: String { Self.statsKey(scale) }

    public static func statsKey(_ scale: Scale) -> String { "\(statsPrefix)\(scale.tonic.ascii)-\(scale.type.rawValue)" }

    /// The way up, as written in treble clef. Two octaves start lower when that takes fewer ledger lines.
    public var written: [SpelledPitch] {
        let start = octaves > 1 && scale.tonic.letter >= .f ? ScaleItem.octave - 1 : ScaleItem.octave
        let names = scale.notes ?? []
        return (0..<octaves).flatMap { octave in
            let tonic = scale.tonic.pitch(octave: start + octave)
            return zip(names, scale.type.letterSteps).map { name, letters in
                SpelledPitch(name.letter, name.accidental, octave: tonic.natural(offsetBy: letters).octave)
            }
        } + [scale.tonic.pitch(octave: start + octaves)]
    }

    /// Every note in the order it's played.
    public var pitches: [SpelledPitch] { writtenIndices.map { written[$0] } }

    /// For each note played, which of the written ones it is.
    public var writtenIndices: [Int] {
        let top = octaves * scale.type.semitones.count
        return Array(0...top) + (goesDown ? (0..<top).reversed() : [])
    }

    public var pitch: SpelledPitch { written[0] }

    /// In any octave, but without jumping between them.
    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer { .run(pitches.map(\.midiNumber)) }

    /// Speed is up to the player; what counts is how even it is.
    public func statsTime(responseTime: Duration, onsets: [ContinuousClock.Instant]) -> Duration? {
        Evenness(onsets: onsets).map { .seconds($0.unevenness) }
    }
}

/// A sound to play over.
public enum DroneKind: String, CaseIterable, Codable, Sendable {
    case tonic, tonicAndFifth

    public var title: String {
        switch self {
        case .tonic: "Tonic"
        case .tonicAndFifth: "Tonic and Fifth"
        }
    }

    /// The keys to hold: low, out of the way of the hands.
    public func notes(on tonic: PitchName) -> [Int] {
        // F2 to E3, and the octave above for something to tune the ear to on small speakers.
        let low = 41 + (tonic.pitchClass - 5 + 12) % 12
        return self == .tonic ? [low, low + 12] : [low, low + 7, low + 12]
    }
}

/// Scale Practice's settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct ScalePracticeSettings: Codable, Sendable, Equatable {
    public var types: Set<ScaleType> = [.major]
    /// Scales with up to this many sharps or flats in their notes.
    public var maxAccidentals = 1
    public var octaves = 1
    public var goesDown = true
    /// The same scale comes again until it was played without a wrong note.
    public var repeatsAfterMistakes = true
    public var droneIsOn = true
    public var drone: DroneKind = .tonic
    /// 0…1.
    public var droneVolume = 0.5
    /// Plays along while improvising.
    public var band = BandSettings()

    public static let octaveChoices = 1...2

    public init() {}

    public var scales: [Scale] {
        ScaleType.allCases.filter(types.contains).flatMap { type in
            Scale.tonics(for: type).map { Scale(tonic: $0, type: type) }.filter { abs($0.accidentalCount) <= maxAccidentals }
        }
    }

    public func candidates() -> [ScaleRunItem] {
        scales.map { ScaleRunItem(scale: $0, octaves: octaves, goesDown: goesDown) }
    }

    private enum CodingKeys: String, CodingKey {
        case types, maxAccidentals, octaves, goesDown, repeatsAfterMistakes, droneIsOn, drone, droneVolume, band
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = ScalePracticeSettings()
        let types = (try? c.decodeIfPresent([String].self, forKey: .types))?.compactMap(ScaleType.init(rawValue:))
        self.types = types.flatMap { $0.isEmpty ? nil : Set($0) } ?? d.types
        maxAccidentals = (try c.decodeIfPresent(Int.self, forKey: .maxAccidentals) ?? d.maxAccidentals).clamped(to: ScaleSettings.accidentalChoices)
        octaves = (try c.decodeIfPresent(Int.self, forKey: .octaves) ?? d.octaves).clamped(to: Self.octaveChoices)
        goesDown = try c.decodeIfPresent(Bool.self, forKey: .goesDown) ?? d.goesDown
        repeatsAfterMistakes = try c.decodeIfPresent(Bool.self, forKey: .repeatsAfterMistakes) ?? d.repeatsAfterMistakes
        droneIsOn = try c.decodeIfPresent(Bool.self, forKey: .droneIsOn) ?? d.droneIsOn
        drone = (try? c.decodeIfPresent(DroneKind.self, forKey: .drone)) ?? d.drone
        droneVolume = (try c.decodeIfPresent(Double.self, forKey: .droneVolume) ?? d.droneVolume).clamped(to: 0...1)
        band = (try? c.decodeIfPresent(BandSettings.self, forKey: .band)) ?? d.band
    }
}
