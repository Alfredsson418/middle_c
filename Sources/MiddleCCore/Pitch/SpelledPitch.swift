/// A pitch as it is written: letter, accidental and octave. Separate from the MIDI number, because
/// enharmonics (C♯4 / D♭4) sound the same but sit in different places on the staff.
///
/// `octave` is scientific and follows the letter, not the sounding pitch: B♯3 sounds as MIDI 60 (same as C4)
/// and C♭4 as MIDI 59 (same as B3). That is standard notation, and it keeps staff positions correct.
public struct SpelledPitch: Codable, Sendable, Hashable {
    public var letter: Letter
    public var accidental: Accidental
    public var octave: Int

    public init(_ letter: Letter, _ accidental: Accidental = .natural, octave: Int) {
        self.letter = letter
        self.accidental = accidental
        self.octave = octave
    }

    public static let middleC = SpelledPitch(.c, octave: 4)

    // MARK: Numbers

    /// MIDI note number. Can fall outside 0...127 for extreme octaves; see `midiNote`.
    public var midiNumber: Int {
        (octave + 1) * 12 + letter.semitone + accidental.offset
    }

    /// MIDI note number, or nil if it is outside the MIDI range.
    public var midiNote: UInt8? {
        (0...127).contains(midiNumber) ? UInt8(midiNumber) : nil
    }

    /// Absolute diatonic step count from C0. One step per letter, ignoring accidentals, which is exactly
    /// what staff position depends on.
    public var diatonicIndex: Int {
        octave * 7 + letter.rawValue
    }

    /// The natural pitch `steps` diatonic steps away (negative = down).
    public func natural(offsetBy steps: Int) -> SpelledPitch {
        let index = diatonicIndex + steps
        let octave = index.floorDivided(by: 7)
        return SpelledPitch(Letter(rawValue: index - octave * 7)!, octave: octave)
    }

    /// The same staff position without the accidental.
    public var natural: SpelledPitch { SpelledPitch(letter, octave: octave) }

    // MARK: Spelling from MIDI

    public enum SpellingPreference: Sendable { case sharp, flat }

    /// The usual spelling of a MIDI note: natural for white keys, otherwise sharp or flat as preferred.
    /// Never returns E♯, B♯, F♭ or C♭.
    public init(midi: Int, preferring preference: SpellingPreference = .sharp) {
        let pitchClass = midi - midi.floorDivided(by: 12) * 12
        let octave = midi.floorDivided(by: 12) - 1
        if let natural = Letter.allCases.first(where: { $0.semitone == pitchClass }) {
            self.init(natural, octave: octave)
        } else {
            switch preference {
            case .sharp:
                self.init(Letter.allCases.last { $0.semitone < pitchClass }!, .sharp, octave: octave)
            case .flat:
                self.init(Letter.allCases.first { $0.semitone > pitchClass }!, .flat, octave: octave)
            }
        }
    }

    /// Every spelling of a MIDI note with at most one accidental, lowest letter first.
    /// For example, 60 gives [B♯3, C4], 61 gives [C♯4, D♭4] and 64 gives [E4, F♭4].
    public static func spellings(ofMIDI midi: Int) -> [SpelledPitch] {
        var result: [SpelledPitch] = []
        let base = SpelledPitch(midi: midi).natural
        for steps in -1...1 {
            let candidate = base.natural(offsetBy: steps)
            for accidental in Accidental.allCases {
                let spelled = SpelledPitch(candidate.letter, accidental, octave: candidate.octave)
                if spelled.midiNumber == midi { result.append(spelled) }
            }
        }
        return result.sorted { $0.diatonicIndex < $1.diatonicIndex }
    }

    /// E♯, B♯, F♭ and C♭: correct spellings, but they rarely matter to beginners, so they are excluded by default.
    public var isRareSpelling: Bool {
        switch (letter, accidental) {
        case (.e, .sharp), (.b, .sharp), (.f, .flat), (.c, .flat): true
        default: false
        }
    }

    // MARK: Names

    /// Display name such as "C♯4", with the octave shown in the chosen convention.
    public func name(_ naming: OctaveNaming = .scientific) -> String {
        "\(letter.name)\(accidental.symbol)\(octave + naming.displayOffset)"
    }

    /// Name without octave, e.g. "D♭".
    public var pitchClassName: String { "\(letter.name)\(accidental.symbol)" }

    /// Stable ASCII identifier in scientific octaves, e.g. "C#4". Used as a persistence key.
    public var id: String { "\(letter.name)\(accidental.ascii)\(octave)" }

    /// Parses "C4", "C#4", "Db4", "C♯4", "B♭-1" (scientific octaves). Mainly for tests and readable constants.
    public init?(_ text: String) {
        var rest = Substring(text)
        guard let first = rest.popFirst(), let letter = Letter(name: first) else { return nil }
        var accidental = Accidental.natural
        if let next = rest.first {
            switch next {
            case "#", "♯": accidental = .sharp; rest.removeFirst()
            case "b", "♭": accidental = .flat; rest.removeFirst()
            default: break
            }
        }
        guard let octave = Int(rest) else { return nil }
        self.init(letter, accidental, octave: octave)
    }
}

extension SpelledPitch: Comparable {
    /// Ordered by sounding pitch, then by staff position (so B♯3 sorts before C4).
    public static func < (lhs: SpelledPitch, rhs: SpelledPitch) -> Bool {
        (lhs.midiNumber, lhs.diatonicIndex) < (rhs.midiNumber, rhs.diatonicIndex)
    }
}

extension SpelledPitch: Identifiable {}

extension SpelledPitch: CustomStringConvertible {
    public var description: String { name() }
}

extension Int {
    /// Division rounding toward negative infinity (Swift's `/` truncates toward zero).
    func floorDivided(by divisor: Int) -> Int {
        let q = self / divisor
        return (self % divisor != 0 && (self < 0) != (divisor < 0)) ? q - 1 : q
    }
}
