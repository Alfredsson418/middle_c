/// A range of staff positions on one clef, from which practice notes are drawn.
///
/// Defined by natural pitches (the lowest and highest staff positions). With accidentals on, a sharp or flat
/// shares its natural's position, so A♭3 belongs to a range whose lowest note is A3. Reading is about staff
/// position, and the sounding range barely changes.
public struct NoteRange: Codable, Sendable, Hashable {
    public var low: SpelledPitch
    public var high: SpelledPitch

    /// Accidentals are stripped: the range is about staff positions. The bounds are swapped if reversed.
    public init(low: SpelledPitch, high: SpelledPitch) {
        let (a, b) = (low.natural, high.natural)
        (self.low, self.high) = a.diatonicIndex <= b.diatonicIndex ? (a, b) : (b, a)
    }

    public func contains(_ pitch: SpelledPitch) -> Bool {
        (low.diatonicIndex...high.diatonicIndex).contains(pitch.diatonicIndex)
    }

    /// Natural pitches from low to high.
    public var naturals: [SpelledPitch] {
        (0...(high.diatonicIndex - low.diatonicIndex)).map { low.natural(offsetBy: $0) }
    }

    /// Every practice pitch in the range, ordered by staff position (flat, natural, sharp at each position).
    /// With accidentals both spellings of each black key are included, so picking uniformly from this list
    /// already chooses sharp or flat spelling at random.
    public func pitches(includeAccidentals: Bool, includeRareSpellings: Bool = false) -> [SpelledPitch] {
        guard includeAccidentals else { return naturals }
        return naturals.flatMap { natural in
            [Accidental.flat, .natural, .sharp]
                .map { SpelledPitch(natural.letter, $0, octave: natural.octave) }
                .filter { includeRareSpellings || !$0.isRareSpelling }
        }
    }
}

/// Range presets, expressed as staff positions so they mean the same thing for both clefs.
/// Each ledger-line preset extends up to the note sitting *on* the outermost ledger line.
public enum RangePreset: String, CaseIterable, Codable, Sendable {
    case staffOnly
    case oneLedgerLine
    case twoLedgerLines
    case custom

    public var title: String {
        switch self {
        case .staffOnly: "Staff only"
        case .oneLedgerLine: "+1 ledger line"
        case .twoLedgerLines: "+2 ledger lines"
        case .custom: "Custom"
        }
    }

    /// Staff positions for the preset; nil for `.custom`.
    public var staffPositions: ClosedRange<Int>? {
        switch self {
        case .staffOnly: Clef.bottomLinePosition...Clef.topLinePosition
        case .oneLedgerLine: (Clef.bottomLinePosition - 2)...(Clef.topLinePosition + 2)
        case .twoLedgerLines: (Clef.bottomLinePosition - 4)...(Clef.topLinePosition + 4)
        case .custom: nil
        }
    }

    /// Treble: E4–F5, C4–A5, A3–C6. Bass: G2–A3, E2–C4, C2–E4.
    public func range(for clef: Clef) -> NoteRange? {
        guard let positions = staffPositions else { return nil }
        return NoteRange(low: clef.pitch(atStaffPosition: positions.lowerBound),
                         high: clef.pitch(atStaffPosition: positions.upperBound))
    }
}
