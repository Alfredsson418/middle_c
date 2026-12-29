/// Chord qualities asked in Chord Identification: triads and sevenths, stacked in 3rds, then the more colourful ones. Raw values are part of the stats keys.
public enum ChordQuality: String, CaseIterable, Codable, Sendable {
    case major, minor, diminished, augmented
    case dominant7, major7, minor7, halfDiminished7, diminished7
    case suspended4, suspended2, dominant7Suspended4
    case major6, minor6, added9
    case dominant9, major9, minor9
    case minorMajor7, augmented7

    /// What belongs together in menus and lessons.
    public enum Group: String, CaseIterable, Sendable {
        case triads, sevenths, suspended, added, ninths, rareSevenths

        public var title: String {
            switch self {
            case .triads: "Triads"
            case .sevenths: "Sevenths"
            case .suspended: "Suspended"
            case .added: "Sixths and Added Notes"
            case .ninths: "Ninths"
            case .rareSevenths: "Rarer Sevenths"
            }
        }

        public var qualities: [ChordQuality] {
            switch self {
            case .triads: ChordQuality.triads
            case .sevenths: ChordQuality.sevenths
            case .suspended: [.suspended4, .suspended2, .dominant7Suspended4]
            case .added: [.major6, .minor6, .added9]
            case .ninths: [.dominant9, .major9, .minor9]
            case .rareSevenths: [.minorMajor7, .augmented7]
            }
        }
    }

    public var group: Group { facts.group }

    /// Asked for often, so worked out once.
    private struct Facts {
        let group: Group, template: ChordTemplate, tones: [ChordTemplate.Tone]

        init(_ quality: ChordQuality) {
            group = Group.allCases.first { $0.qualities.contains(quality) }!
            template = ChordTemplate.all.first { $0.name == quality.title }!
            let hasNinth = group == .ninths || quality == .added9
            tones = hasNinth ? template.tones.filter { $0.letters != 1 } + [ChordTemplate.Tone(semitones: 14, letters: 8)] : template.tones
        }
    }

    private static let facts = Dictionary(uniqueKeysWithValues: allCases.map { ($0, Facts($0)) })
    private var facts: Facts { Self.facts[self]! }

    /// Everything beyond the triads and sevenths of a key.
    public static let colourful: [ChordQuality] = Group.allCases.dropFirst(2).flatMap(\.qualities)

    public static let triads: [ChordQuality] = [.major, .minor, .diminished, .augmented]
    public static let sevenths: [ChordQuality] = [.dominant7, .major7, .minor7, .halfDiminished7, .diminished7]

    /// The analyser's template, which carries the symbol and the tones' semitones and letters.
    public var template: ChordTemplate { facts.template }

    /// From the root up as they're stacked, a 9th above everything else.
    public var tones: [ChordTemplate.Tone] { facts.tones }

    /// Ways to turn it, the root position included. A 9th stays on top, and a sixth chord on its 6th is a plain minor seventh.
    public var inversionCount: Int {
        switch group {
        case .ninths: 1
        case .added: self == .added9 ? 1 : 3
        default: tones.count
        }
    }

    /// "major", "dominant seventh" … (the template's name).
    public var title: String {
        switch self {
        case .major, .minor, .diminished, .augmented: rawValue
        case .dominant7: "dominant seventh"
        case .major7: "major seventh"
        case .minor7: "minor seventh"
        case .halfDiminished7: "half-diminished seventh"
        case .diminished7: "diminished seventh"
        case .suspended4: "suspended fourth"
        case .suspended2: "suspended second"
        case .dominant7Suspended4: "dominant seventh suspended fourth"
        case .major6: "major sixth"
        case .minor6: "minor sixth"
        case .added9: "added ninth"
        case .dominant9: "dominant ninth"
        case .major9: "major ninth"
        case .minor9: "minor ninth"
        case .minorMajor7: "minor major seventh"
        case .augmented7: "augmented seventh"
        }
    }

    /// From the root to the highest tone, in letters.
    var letterSpan: Int { tones.map(\.letters).max() ?? 0 }

    public var isSeventh: Bool { Self.sevenths.contains(self) }

    /// "", "m", "°", "+", "7", "maj7" …
    public var symbolSuffix: String { template.symbol }

    /// Minor-type chords prefer sharp roots on black keys (C♯m, F♯m, G♯m); others flat ones (D♭, E♭, A♭, B♭).
    var prefersSharpRoots: Bool {
        switch self {
        case .minor, .diminished, .minor7, .halfDiminished7, .diminished7, .minor6, .minor9, .minorMajor7: true
        case .major, .augmented, .dominant7, .major7, .suspended4, .suspended2, .dominant7Suspended4, .major6, .added9, .dominant9, .major9,
             .augmented7: false
        }
    }

    /// Chords on the fifth note of a key: F♯7, the V of B, is far more common than G♭7 with its F♭.
    var isDominant: Bool { [.dominant7, .dominant7Suspended4, .dominant9].contains(self) }
}

/// A chord on a root, spelled: each tone takes the letter its interval implies (A♭ minor is A♭ C♭ E♭).
public struct SpelledChord: Hashable, Sendable {
    public let root: PitchName
    public let quality: ChordQuality

    public init(root: PitchName, quality: ChordQuality) {
        self.root = root
        self.quality = quality
    }

    /// Its tones from the root up, spelled; nil if a tone would need a double sharp or flat.
    public var notes: [PitchName]? {
        var names: [PitchName] = []
        for tone in quality.tones {
            let letter = Letter(rawValue: (root.letter.rawValue + tone.letters) % 7)!
            var offset = ((root.pitchClass + tone.semitones - letter.semitone) % 12 + 12) % 12
            if offset > 6 { offset -= 12 }
            guard let accidental = Accidental(rawValue: offset) else { return nil }
            names.append(PitchName(letter: letter, accidental: accidental))
        }
        return names
    }

    /// Letters above the root for each tone (0, 2, 4 for triads, then 6, and 8 for a 9th).
    public var letterSteps: [Int] { quality.tones.map(\.letters) }

    /// "Am", "B♭", "F♯°".
    public var symbol: String { "\(root)\(quality.symbolSuffix)" }

    /// "A minor".
    public var name: String { "\(root) \(quality.title)" }

    /// One spelling per key (up to 12 roots), naturals first then black keys, each spelled the usual way for the
    /// quality and switched to its enharmonic twin if that avoids a double accidental (G♭+, not F♯+).
    public static func roots(for quality: ChordQuality, blackKeys: Bool) -> [PitchName] {
        // Chords needing a double accidental are left out: B+ and B+7 (F𝄪), C°7 (B𝄫) and F°7 (E𝄫).
        let naturals = ["C", "D", "E", "F", "G", "A", "B"].map { PitchName($0)! }
            .filter { SpelledChord(root: $0, quality: quality).notes != nil }
        guard blackKeys else { return naturals }
        let pairs: [(String, String)] = [("C#", "Db"), ("D#", "Eb"), ("F#", "Gb"), ("G#", "Ab"), ("A#", "Bb")]
        let black = pairs.compactMap { sharp, flat -> PitchName? in
            let sharpFirst = quality.prefersSharpRoots ? sharp != "D#" && sharp != "A#" : quality.isDominant && sharp == "F#"
            let preferred = sharpFirst ? [sharp, flat] : [flat, sharp]
            return preferred.map { PitchName($0)! }.first { SpelledChord(root: $0, quality: quality).notes != nil }
        }
        return naturals + black
    }
}

/// How a chord is asked.
public enum ChordPresentation: String, CaseIterable, Codable, Sendable {
    /// A lead-sheet symbol ("Am", "C/E"): play it in any voicing (with the named bass, for a slash chord).
    case symbol
    /// Written on the staff: play those notes, with the written bottom note in the bass (any octave).
    case staff

    public var title: String {
        switch self {
        case .symbol: "Symbol"
        case .staff: "Staff"
        }
    }
}

/// Chord Identification: a chord as a symbol or on the staff, and you play it. Stats are keyed by chord and
/// presentation (`chords:A-minor-symbol`); inversions share their chord's key.
public struct ChordItem: QuizItem {
    public var chord: SpelledChord
    public var presentation: ChordPresentation
    /// 0 root position, 1 first inversion (3rd in the bass), 2 second inversion (5th in the bass),
    /// 3 third inversion (7th in the bass; sevenths only).
    public var inversion: Int
    /// Staff for `.staff`; nil for symbols.
    public var clef: Clef?
    /// The voicing: written notes for `.staff`, the sound played back for `.symbol`. Bottom to top.
    public var pitches: [SpelledPitch]

    public static let statsPrefix = "chords:"

    /// A voicing in close position: the chord's tones, rotated for the inversion, stacked upward from the bass,
    /// with the root in `rootOctave` (scientific). Nil if the chord can't be spelled.
    public static func voicing(_ chord: SpelledChord, inversion: Int, rootOctave: Int) -> [SpelledPitch]? {
        guard let names = chord.notes else { return nil }
        let rootNatural = SpelledPitch(chord.root.letter, octave: rootOctave)
        let steps = chord.letterSteps
        let count = names.count
        return (0..<count).map { i in
            let index = (i + inversion) % count
            let letters = steps[index] + ((i + inversion) / count) * 7
            let natural = rootNatural.natural(offsetBy: letters)
            return SpelledPitch(names[index].letter, names[index].accidental, octave: natural.octave)
        }
    }

    public init?(chord: SpelledChord, presentation: ChordPresentation, inversion: Int = 0, clef: Clef? = nil,
                 rootOctave: Int) {
        guard let pitches = Self.voicing(chord, inversion: inversion, rootOctave: rootOctave) else { return nil }
        self.chord = chord
        self.presentation = presentation
        self.inversion = inversion
        self.clef = presentation == .staff ? (clef ?? .treble) : nil
        self.pitches = pitches
    }

    public var pitch: SpelledPitch { pitches[0] }
    public var answerKeys: [Int] { pitches.map(\.midiNumber) }

    public var statsKey: String { Self.statsKey(chord, presentation) }

    public static func statsKey(_ chord: SpelledChord, _ presentation: ChordPresentation) -> String {
        "\(statsPrefix)\(chord.root.ascii)-\(chord.quality.rawValue)-\(presentation.rawValue)"
    }

    /// The bass note's name (the root, or the inverted chord's bottom tone).
    public var bass: PitchName { PitchName(letter: pitches[0].letter, accidental: pitches[0].accidental) }

    /// "Am", or "Am/C" for an inversion.
    public var symbol: String { inversion == 0 ? chord.symbol : "\(chord.symbol)/\(bass)" }

    private var pitchClasses: Set<Int> { Set(pitches.map { (($0.midiNumber % 12) + 12) % 12 }) }

    /// A root-position symbol takes any voicing; a slash chord or a written chord also needs the right bass.
    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer {
        let bass = ((pitches[0].midiNumber % 12) + 12) % 12
        if presentation == .symbol && inversion == 0 {
            return .chord(pitchClasses, matching: .pitchClasses)
        }
        return .chord(pitchClasses, matching: .pitchClassesWithBass(bass))
    }

    /// "A minor", "A minor, first inversion".
    public var spokenName: String {
        switch inversion {
        case 1: "\(chord.name), first inversion"
        case 2: "\(chord.name), second inversion"
        case 3: "\(chord.name), third inversion"
        default: chord.name
        }
    }
}

/// Chord Identification's settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct ChordSettings: Codable, Sendable, Equatable {
    public var qualities: Set<ChordQuality> = [.major, .minor]
    public var presentations: Set<ChordPresentation> = [.symbol, .staff]
    /// Staff for written chords.
    public var clef: ClefSetting = .treble
    public var inversions = false
    /// Roots on black keys (D♭, E♭, F♯, A♭, B♭ …). Off: the seven naturals.
    public var blackKeyRoots = false

    /// Staff positions a written chord may use: the staff plus one ledger line each side.
    public static let positions = -2...10

    /// Ninths are taller, and may go a ledger line further.
    static func positions(for quality: ChordQuality) -> ClosedRange<Int> { quality.letterSpan > 6 ? -2...12 : positions }

    public init() {}

    public var chords: [SpelledChord] {
        ChordQuality.allCases.filter(qualities.contains).flatMap { quality in
            SpelledChord.roots(for: quality, blackKeys: blackKeyRoots).map { SpelledChord(root: $0, quality: quality) }
        }
    }

    public func candidates() -> [ChordItem] {
        var items: [ChordItem] = []
        for chord in chords {
            for inversion in 0..<(inversions ? chord.quality.inversionCount : 1) {
                if presentations.contains(.symbol), let item = Self.symbolItem(chord, inversion: inversion) {
                    items.append(item)
                }
                guard presentations.contains(.staff) else { continue }
                for clef in clef.clefs {
                    for octave in 1...6 {
                        guard let item = ChordItem(chord: chord, presentation: .staff, inversion: inversion, clef: clef,
                                                   rootOctave: octave),
                              item.pitches.allSatisfy({ Self.positions(for: chord.quality).contains(clef.staffPosition(of: $0)) })
                        else { continue }
                        items.append(item)
                    }
                }
            }
        }
        return items
    }

    /// Symbols sound in the middle of the keyboard: the lowest voicing whose bass is G3 or higher.
    static func symbolItem(_ chord: SpelledChord, inversion: Int) -> ChordItem? {
        for octave in 2...4 {
            if let item = ChordItem(chord: chord, presentation: .symbol, inversion: inversion, rootOctave: octave),
               item.pitches[0].midiNumber >= 55 {
                return item
            }
        }
        return nil
    }

    private enum CodingKeys: String, CodingKey { case qualities, presentations, clef, inversions, blackKeyRoots }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = ChordSettings()
        let qualities = (try? c.decodeIfPresent([String].self, forKey: .qualities))?.compactMap(ChordQuality.init(rawValue:))
        self.qualities = qualities.flatMap { $0.isEmpty ? nil : Set($0) } ?? d.qualities
        let presentations = (try? c.decodeIfPresent([String].self, forKey: .presentations))?
            .compactMap(ChordPresentation.init(rawValue:))
        self.presentations = presentations.flatMap { $0.isEmpty ? nil : Set($0) } ?? d.presentations
        clef = (try? c.decodeIfPresent(ClefSetting.self, forKey: .clef)) ?? d.clef
        inversions = try c.decodeIfPresent(Bool.self, forKey: .inversions) ?? d.inversions
        blackKeyRoots = try c.decodeIfPresent(Bool.self, forKey: .blackKeyRoots) ?? d.blackKeyRoots
    }
}
