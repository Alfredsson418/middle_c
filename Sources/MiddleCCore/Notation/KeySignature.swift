/// A sign written in front of a note. Unlike `Accidental` (what a pitch *is*), this is what's *drawn*: in a key
/// signature an F♯ needs no sign in G major, and an F natural needs a natural sign (♮).
public enum AccidentalSign: Sendable, Hashable {
    case sharp, flat, natural

    /// The sign that spells an accidental with no key signature: none for a natural note.
    public init?(_ accidental: Accidental) {
        switch accidental {
        case .sharp: self = .sharp
        case .flat: self = .flat
        case .natural: return nil
        }
    }

    public var symbol: String {
        switch self {
        case .sharp: "♯"
        case .flat: "♭"
        case .natural: "♮"
        }
    }
}

/// A key signature: up to seven sharps or flats, written after the clef in a fixed order, that apply to every
/// note of that letter. Stored as a position on the line of fifths: 2 is two sharps (D major, B minor), −3 is
/// three flats (E♭ major, C minor), 0 none.
///
/// Answers don't change with the key: they still compare MIDI numbers. Only what's drawn does.
public struct KeySignature: Hashable, Sendable, Codable {
    public let fifths: Int

    /// Nil outside −7…7.
    public init?(fifths: Int) {
        guard (-7...7).contains(fifths) else { return nil }
        self.fifths = fifths
    }

    /// No sharps or flats: C major, A minor.
    public static let none = KeySignature(fifths: 0)!

    /// The signature a scale is written with, derived from its spelled notes: major, natural minor and the
    /// modes use their own notes (D dorian has none, like C major). Harmonic and melodic minor use natural minor's, with
    /// the raised notes written as accidentals, as in printed music. Nil for scales that aren't written with a
    /// signature of their own (pentatonic, blues) and for spellings beyond seven sharps or flats.
    public init?(_ scale: Scale) {
        let written: Scale
        switch scale.type {
        case .major, .naturalMinor, .dorian, .phrygian, .lydian, .mixolydian: written = scale
        case .harmonicMinor, .melodicMinor: written = Scale(tonic: scale.tonic, type: .naturalMinor)
        case .majorPentatonic, .minorPentatonic, .blues: return nil
        }
        guard let notes = written.notes else { return nil }
        // A key signature has only sharps or only flats.
        let accidentals = Set(notes.map(\.accidental)).subtracting([.natural])
        guard accidentals.count <= 1 else { return nil }
        self.init(fifths: written.accidentalCount)
    }

    /// Sharp order. Flats go the other way: B E A D G C F.
    public static let sharpOrder: [Letter] = [.f, .c, .g, .d, .a, .e, .b]

    /// The accidental this signature uses: sharp, flat, or natural for none.
    public var accidental: Accidental {
        fifths > 0 ? .sharp : fifths < 0 ? .flat : .natural
    }

    /// The letters it alters, in the order they're written.
    public var letters: [Letter] {
        fifths >= 0 ? Array(Self.sharpOrder.prefix(fifths)) : Array(Self.sharpOrder.reversed().prefix(-fifths))
    }

    /// What a note of this letter is in the key, before any accidental.
    public func accidental(for letter: Letter) -> Accidental {
        letters.contains(letter) ? accidental : .natural
    }

    /// The pitch a note at this staff position is read as: F on the top treble line is F♯ in G major.
    public func pitch(atStaffPosition position: Int, clef: Clef) -> SpelledPitch {
        var pitch = clef.pitch(atStaffPosition: position)
        pitch.accidental = accidental(for: pitch.letter)
        return pitch
    }

    /// The sign to write before a note in this key: none when the signature already gives it its accidental,
    /// a natural sign when it cancels the signature. (One note at a time: no carrying through a bar.)
    public func sign(for pitch: SpelledPitch) -> AccidentalSign? {
        guard pitch.accidental != accidental(for: pitch.letter) else { return nil }
        return AccidentalSign(pitch.accidental) ?? .natural
    }

    /// Where each sharp or flat sits on the staff, in written order. Each letter goes in the one octave that
    /// keeps the pattern compact: in treble, sharps between the 2nd space and the space above the staff
    /// (F♯ on the top line, C♯ in the 3rd space …), flats between the 1st space and the 4th space (B♭ on the
    /// middle line, E♭ in the top space …). The bass clef pattern is the same, one line (two positions) lower.
    public func staffPositions(clef: Clef) -> [Int] {
        let treble = fifths >= 0 ? 3...9 : 1...7
        let window = clef == .treble ? treble : (treble.lowerBound - 2)...(treble.upperBound - 2)
        return letters.map { letter in
            let low = clef.staffPosition(of: SpelledPitch(letter, octave: 0))
            // Positions of this letter in every octave are `low + 7k`: take the one inside the window.
            let k = Int((Double(window.lowerBound - low) / 7).rounded(.up))
            return low + 7 * k
        }
    }

    /// The major key with this signature: G for one sharp, E♭ for three flats.
    public var majorTonic: PitchName { Self.pitchName(fifths: fifths) }

    /// The relative minor: E for one sharp, C for three flats.
    public var minorTonic: PitchName { Self.pitchName(fifths: fifths + 3) }

    /// "No sharps or flats", "1 sharp", "3 flats".
    public var name: String {
        switch fifths {
        case 0: "No sharps or flats"
        case 1: "1 sharp"
        case -1: "1 flat"
        case 2...: "\(fifths) sharps"
        default: "\(-fifths) flats"
        }
    }

    /// The pitch name at a position on the line of fifths (C 0, G 1, F −1, F♯ 6, C♭ −7): the inverse of
    /// `PitchName.fifths`.
    static func pitchName(fifths: Int) -> PitchName {
        let naturals: [Letter] = [.f, .c, .g, .d, .a, .e, .b]   // fifths −1 … 5
        let index = fifths + 1
        let letter = naturals[((index % 7) + 7) % 7]
        let sharps = Int((Double(index) / 7).rounded(.down))
        return PitchName(letter: letter, accidental: Accidental(rawValue: sharps) ?? .natural)
    }
}
