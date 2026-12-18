/// Keyboard Geography: a note *name* is shown and you find the key, without a staff in between.
///
/// Stats are keyed `geography:F#` when any octave counts and `geography:F#3` when a given octave is asked,
/// since naming octaves is a separate skill from finding the key.
public struct GeographyItem: QuizItem, Codable {
    public var pitch: SpelledPitch
    /// False: any octave counts, and `pitch.octave` only decides what the target sounds like.
    public var octaveMatters: Bool

    public init(pitch: SpelledPitch, octaveMatters: Bool) {
        self.pitch = pitch
        self.octaveMatters = octaveMatters
    }

    public static let statsPrefix = "geography:"

    public var statsKey: String {
        Self.statsPrefix + (octaveMatters ? pitch.id : "\(pitch.letter.name)\(pitch.accidental.ascii)")
    }

    /// What's shown: "F♯", or "F♯3" in the chosen octave naming.
    public func prompt(_ naming: OctaveNaming) -> String {
        octaveMatters ? pitch.name(naming) : pitch.pitchClassName
    }
}

/// Whether an answer must be in a particular octave. Shared by modes that ask for a single key.
public enum OctaveMode: String, CaseIterable, Codable, Sendable {
    /// Any octave of the right note counts.
    case any
    /// Only the exact key counts.
    case given

    public var title: String {
        switch self {
        case .any: "Any Octave"
        case .given: "Given Octave"
        }
    }
}

/// Keyboard Geography's settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct GeographySettings: Codable, Sendable, Equatable {
    public typealias OctaveMode = MiddleCCore.OctaveMode

    public var octaveMode: OctaveMode = .any
    public var includeAccidentals = false
    public var includeRareSpellings = false
    /// Scientific octave numbers, inclusive, for `.given`. Default C2–B5: the middle four octaves.
    public var lowestOctave = 2
    public var highestOctave = 5

    /// Octaves offered in Settings: every C from C1 to C7 starts one that fits on an 88-key piano.
    public static let octaveChoices = 1...7
    /// Octave of the sound for `.any` prompts.
    public static let soundingOctave = 4

    public init() {}

    public var octaves: ClosedRange<Int> {
        min(lowestOctave, highestOctave)...max(lowestOctave, highestOctave)
    }

    /// Names to ask for, one octave: naturals, plus sharps and flats if on.
    public var spellings: [SpelledPitch] {
        Letter.allCases.flatMap { letter in
            (includeAccidentals ? [Accidental.flat, .natural, .sharp] : [.natural])
                .map { SpelledPitch(letter, $0, octave: Self.soundingOctave) }
                .filter { includeRareSpellings || !$0.isRareSpelling }
        }
    }

    public func candidates() -> [GeographyItem] {
        switch octaveMode {
        case .any:
            return spellings.map { GeographyItem(pitch: $0, octaveMatters: false) }
        case .given:
            return octaves.flatMap { octave in
                spellings.map { GeographyItem(pitch: SpelledPitch($0.letter, $0.accidental, octave: octave),
                                              octaveMatters: true) }
            }
            .filter { (21...108).contains($0.pitch.midiNumber) }
        }
    }

    private enum CodingKeys: String, CodingKey {
        case octaveMode, includeAccidentals, includeRareSpellings, lowestOctave, highestOctave
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = GeographySettings()
        octaveMode = (try? c.decodeIfPresent(OctaveMode.self, forKey: .octaveMode)) ?? d.octaveMode
        includeAccidentals = try c.decodeIfPresent(Bool.self, forKey: .includeAccidentals) ?? d.includeAccidentals
        includeRareSpellings = try c.decodeIfPresent(Bool.self, forKey: .includeRareSpellings) ?? d.includeRareSpellings
        lowestOctave = (try c.decodeIfPresent(Int.self, forKey: .lowestOctave) ?? d.lowestOctave).clamped(to: Self.octaveChoices)
        highestOctave = (try c.decodeIfPresent(Int.self, forKey: .highestOctave) ?? d.highestOctave).clamped(to: Self.octaveChoices)
    }
}
