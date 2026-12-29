/// An interval between two *spelled* notes: the number counts letter names (C up to E is a 3rd whatever the
/// accidentals), the quality comes from the semitones. C–E♭ is a minor 3rd; C–D♯, the same keys, is an
/// augmented 2nd. Reading is about the number: it's the shape on the staff.
///
/// Not the chord analyser's `Interval`, which names what's *heard* from MIDI numbers alone.
public struct SpelledInterval: Hashable, Sendable {
    public enum Quality: String, Sendable, CaseIterable {
        case diminished = "d", minor = "m", perfect = "P", major = "M", augmented = "A"

        public var name: String {
            switch self {
            case .diminished: "diminished"
            case .minor: "minor"
            case .perfect: "perfect"
            case .major: "major"
            case .augmented: "augmented"
            }
        }
    }

    /// 1 (unison) to 8 (octave).
    public let number: Int
    public let quality: Quality

    public init(number: Int, quality: Quality) {
        self.number = number
        self.quality = quality
    }

    /// The interval from `lower` up to `upper`; nil past an octave, downward, or doubly augmented/diminished.
    public init?(from lower: SpelledPitch, to upper: SpelledPitch) {
        let number = upper.diatonicIndex - lower.diatonicIndex + 1
        guard (1...8).contains(number) else { return nil }
        let semitones = upper.midiNumber - lower.midiNumber
        let quality: Quality?
        switch number {
        case 1, 4, 5, 8:
            let base = [1: 0, 4: 5, 5: 7, 8: 12][number]!
            quality = [-1: .diminished, 0: .perfect, 1: .augmented][semitones - base]
        default:
            let major = [2: 2, 3: 4, 6: 9, 7: 11][number]!
            quality = [-2: .diminished, -1: .minor, 0: .major, 1: .augmented][semitones - major]
        }
        guard let quality, !(number == 1 && quality == .diminished) else { return nil }
        self.init(number: number, quality: quality)
    }

    /// Whether this is a perfect-type number (unison, 4th, 5th, octave).
    public static func isPerfectType(_ number: Int) -> Bool { [1, 4, 5, 8].contains(number) }

    /// "M3", "P5", "A4".
    public var shortName: String { "\(quality.rawValue)\(number)" }

    /// "2nd", "3rd", … "octave".
    public static func numberName(_ number: Int) -> String {
        switch number {
        case 1: "unison"
        case 2: "2nd"
        case 3: "3rd"
        case 8: "octave"
        default: "\(number)th"
        }
    }

    /// "major 3rd", "perfect octave", "augmented 4th".
    public var name: String { "\(quality.name) \(Self.numberName(number))" }

    /// Semitones from the lower note to the upper.
    public var semitones: Int {
        let base = Self.isPerfectType(number) ? [1: 0, 4: 5, 5: 7, 8: 12][number]! : [2: 2, 3: 4, 6: 9, 7: 11][number]!
        switch quality {
        case .perfect, .major: return base
        case .minor: return base - 1
        case .diminished: return base - (Self.isPerfectType(number) ? 1 : 2)
        case .augmented: return base + 1
        }
    }
}

/// How the two notes are written and played.
public enum IntervalPresentation: String, CaseIterable, Codable, Sendable {
    /// Stacked on one stem, played together.
    case harmonic
    /// Lower note first, then the upper.
    case ascending
    /// Upper note first, then the lower.
    case descending

    public var title: String {
        switch self {
        case .harmonic: "Stacked"
        case .ascending: "Upward"
        case .descending: "Downward"
        }
    }

    /// Short form in stats keys.
    public var statsName: String {
        switch self {
        case .harmonic: "stacked"
        case .ascending: "up"
        case .descending: "down"
        }
    }
}

/// Interval Reading: two notes on a staff, and you play both. Stats are keyed by interval and how it's
/// written (`intervals:M3-up`), not by the notes: the shape is the skill.
public struct IntervalItem: QuizItem {
    public var lower: SpelledPitch
    public var upper: SpelledPitch
    public var clef: Clef
    public var presentation: IntervalPresentation

    /// nil if the notes don't make a supported interval (see `SpelledInterval`).
    public init?(lower: SpelledPitch, upper: SpelledPitch, clef: Clef, presentation: IntervalPresentation) {
        guard SpelledInterval(from: lower, to: upper) != nil else { return nil }
        self.lower = lower
        self.upper = upper
        self.clef = clef
        self.presentation = presentation
    }

    public static let statsPrefix = "intervals:"

    public var interval: SpelledInterval { SpelledInterval(from: lower, to: upper)! }

    /// The notes in the order they're written (and played, unless stacked).
    public var notes: [SpelledPitch] {
        presentation == .descending ? [upper, lower] : [lower, upper]
    }

    public var answerKeys: [Int] { notes.map(\.midiNumber) }

    /// The first note to play (the lower, for stacked).
    public var pitch: SpelledPitch { notes[0] }

    public var statsKey: String { Self.statsKey(interval, presentation) }

    public static func statsKey(_ interval: SpelledInterval, _ presentation: IntervalPresentation) -> String {
        "\(statsPrefix)\(interval.shortName)-\(presentation.statsName)"
    }

    /// Always the written keys: an interval played in another octave is a different shape on the staff, and
    /// playing only the right note names would accept an inversion.
    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer {
        switch presentation {
        case .harmonic: .chord([lower.midiNumber, upper.midiNumber], matching: .exactKeys)
        case .ascending, .descending: .sequence(notes.map(\.midiNumber), anyOctave: false)
        }
    }

    /// "major 3rd up, C4 to E4".
    public func spokenName(_ naming: OctaveNaming) -> String {
        let direction = switch presentation {
        case .harmonic: "stacked"
        case .ascending: "up"
        case .descending: "down"
        }
        return "\(interval.name) \(direction), \(notes[0].name(naming)) to \(notes[1].name(naming))"
    }
}

/// Interval Reading's settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct IntervalSettings: Codable, Sendable, Equatable {
    /// Interval numbers asked. Default 2nd to 5th: the shapes to learn first.
    public var numbers: Set<Int> = [2, 3, 4, 5]
    public var presentations: Set<IntervalPresentation> = [.harmonic, .ascending]
    public var clef: ClefSetting = .treble
    /// Sharps and flats on either note. Off: naturals only (which still gives minor, major and the tritone).
    public var includeAccidentals = false

    public static let numberChoices = 2...8
    /// Staff positions either note may use: the staff plus one ledger line each side.
    public static let positions = -2...10

    public init() {}

    /// Qualities asked: minor, major and perfect, plus the tritone (A4, d5) since naturals give it anyway
    /// (F–B, B–F). Other augmented and diminished intervals are spellings, not shapes.
    public static func isIncluded(_ interval: SpelledInterval) -> Bool {
        switch interval.quality {
        case .minor, .major, .perfect: true
        case .augmented: interval.number == 4
        case .diminished: interval.number == 5
        }
    }

    public func candidates() -> [IntervalItem] {
        let accidentals: [Accidental] = includeAccidentals ? [.flat, .natural, .sharp] : [.natural]
        var items: [IntervalItem] = []
        for clef in clef.clefs {
            for lowerPosition in Self.positions {
                let lowerNatural = clef.pitch(atStaffPosition: lowerPosition)
                for number in numbers.sorted() where Self.numberChoices.contains(number) {
                    guard Self.positions.contains(lowerPosition + number - 1) else { continue }
                    let upperNatural = lowerNatural.natural(offsetBy: number - 1)
                    for lowerAccidental in accidentals {
                        for upperAccidental in accidentals {
                            let lower = SpelledPitch(lowerNatural.letter, lowerAccidental, octave: lowerNatural.octave)
                            let upper = SpelledPitch(upperNatural.letter, upperAccidental, octave: upperNatural.octave)
                            guard !lower.isRareSpelling, !upper.isRareSpelling,
                                  let interval = SpelledInterval(from: lower, to: upper),
                                  Self.isIncluded(interval) else { continue }
                            for presentation in IntervalPresentation.allCases where presentations.contains(presentation) {
                                if let item = IntervalItem(lower: lower, upper: upper, clef: clef, presentation: presentation) {
                                    items.append(item)
                                }
                            }
                        }
                    }
                }
            }
        }
        return items
    }

    /// Every interval the settings can produce, smallest first, for the statistics grid.
    public static var allIntervals: [SpelledInterval] {
        numberChoices.flatMap { number -> [SpelledInterval] in
            let qualities: [SpelledInterval.Quality] = SpelledInterval.isPerfectType(number)
                ? [.diminished, .perfect, .augmented] : [.minor, .major]
            return qualities.map { SpelledInterval(number: number, quality: $0) }.filter(isIncluded)
        }
    }

    private enum CodingKeys: String, CodingKey { case numbers, presentations, clef, includeAccidentals }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = IntervalSettings()
        let numbers = (try? c.decodeIfPresent(Set<Int>.self, forKey: .numbers))?.filter(Self.numberChoices.contains)
        self.numbers = numbers.flatMap { $0.isEmpty ? nil : $0 } ?? d.numbers
        let presentations = try? c.decodeIfPresent(Set<IntervalPresentation>.self, forKey: .presentations)
        self.presentations = presentations.flatMap { $0.isEmpty ? nil : $0 } ?? d.presentations
        clef = (try? c.decodeIfPresent(ClefSetting.self, forKey: .clef)) ?? d.clef
        includeAccidentals = try c.decodeIfPresent(Bool.self, forKey: .includeAccidentals) ?? d.includeAccidentals
    }
}
