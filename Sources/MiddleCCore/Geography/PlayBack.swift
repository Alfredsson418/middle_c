/// Play It Back: a note is played, and you find it on the keyboard by ear.
///
/// Items are sounding notes, not spellings (you can't hear whether it was C♯ or D♭), so black keys are
/// spelled with sharps. Stats are keyed `playBack:C#` (any octave) or `playBack:C#4` (exact key).
public struct PlayBackItem: QuizItem, Codable {
    public var pitch: SpelledPitch
    public var octaveMatters: Bool

    public init(midi: Int, octaveMatters: Bool) {
        pitch = SpelledPitch(midi: midi)
        self.octaveMatters = octaveMatters
    }

    public static let statsPrefix = "playBack:"

    public var statsKey: String {
        Self.statsPrefix + (octaveMatters ? pitch.id : "\(pitch.letter.name)\(pitch.accidental.ascii)")
    }

    public func name(_ naming: OctaveNaming) -> String {
        octaveMatters ? pitch.name(naming) : pitch.pitchClassName
    }

    /// The reference played first: the C at or below the target, so the interval heard is always upward
    /// from C (or a unison, for C itself).
    public var referenceMIDI: Int {
        pitch.midiNumber - ((pitch.midiNumber % 12) + 12) % 12
    }
}

/// Play It Back's settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct PlayBackSettings: Codable, Sendable, Equatable {
    /// Any octave by default: hearing *which* note is the skill; the octave comes later.
    public var octaveMode: OctaveMode = .any
    /// White keys only by default: with a C reference, that's hearing degrees of C major.
    public var includeBlackKeys = false
    /// Play the octave's C before each note. Without it, naming a lone note takes absolute pitch.
    public var playReference = true
    /// Scientific octaves the notes come from, inclusive. Default: the octave above middle C.
    public var lowestOctave = 4
    public var highestOctave = 4

    public static let octaveChoices = 1...7

    public init() {}

    public var octaves: ClosedRange<Int> {
        min(lowestOctave, highestOctave)...max(lowestOctave, highestOctave)
    }

    public func candidates() -> [PlayBackItem] {
        var items: [PlayBackItem] = []
        for octave in octaves {
            for offset in 0..<12 {
                let midi = (octave + 1) * 12 + offset
                guard (21...108).contains(midi) else { continue }
                let item = PlayBackItem(midi: midi, octaveMatters: octaveMode == .given)
                // With any octave, C4 and C5 share a stats key but stay separate items, so the sound varies
                // across the chosen octaves.
                if includeBlackKeys || item.pitch.accidental == .natural {
                    items.append(item)
                }
            }
        }
        return items
    }

    private enum CodingKeys: String, CodingKey {
        case octaveMode, includeBlackKeys, playReference, lowestOctave, highestOctave
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = PlayBackSettings()
        octaveMode = (try? c.decodeIfPresent(OctaveMode.self, forKey: .octaveMode)) ?? d.octaveMode
        includeBlackKeys = try c.decodeIfPresent(Bool.self, forKey: .includeBlackKeys) ?? d.includeBlackKeys
        playReference = try c.decodeIfPresent(Bool.self, forKey: .playReference) ?? d.playReference
        lowestOctave = (try c.decodeIfPresent(Int.self, forKey: .lowestOctave) ?? d.lowestOctave).clamped(to: Self.octaveChoices)
        highestOctave = (try c.decodeIfPresent(Int.self, forKey: .highestOctave) ?? d.highestOctave).clamped(to: Self.octaveChoices)
    }
}
