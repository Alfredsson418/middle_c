/// Everything that decides how hard the chords are.
public struct ChordDemand: Sendable, Equatable {
    /// Major chords on these white keys; once there are more kinds, on all.
    public var roots: Set<Letter> = [.c, .f, .g]
    public var qualities: [ChordQuality] = [.major]
    public var hasBlackRoots = false
    /// Staves for written chords; none yet at first.
    public var clefs: [Clef] = []
    /// The furthest: 1 has the 3rd lowest, 2 the 5th, 3 the 7th.
    public var inversion = 0
    /// The most chords in a row.
    public var inARow = 1
    /// 0 to 1: how much more there is of rows, sevenths and black keys.
    public var busyness = 0.0
}

public enum ChordChange: EndlessChange {
    case roots, chords([ChordQuality]), blackKeys, written(Clef), inversion(Int), inARow(Int), busier

    public func apply(to demand: inout ChordDemand) {
        switch self {
        case .roots: demand.roots = Set(Letter.allCases)
        case .chords(let qualities): demand.qualities += qualities
        case .blackKeys: demand.hasBlackRoots = true
        case .written(let clef): demand.clefs.append(clef)
        case .inversion(let inversion): demand.inversion = inversion
        case .inARow(let count): demand.inARow = count
        case .busier: demand.busyness = min(1, demand.busyness + 0.1)
        }
    }

    public var title: String {
        switch self {
        case .roots: "Major chords on every white key"
        case .chords(let qualities): ChordQuality.title(qualities)
        case .blackKeys: "Chords from the black keys"
        case .written(let clef): "Written chords, \(clef.title.lowercased()) clef"
        case .inversion(1): "The 3rd at the bottom"
        case .inversion(2): "The 5th at the bottom"
        case .inversion: "The 7th at the bottom"
        case .inARow(let count): "\(count) chords in a row"
        case .busier: "More of the harder chords"
        }
    }

    public var tip: String {
        switch self {
        case .roots: "From the lowest note, go up four half steps, then three. On D, E, A and B the middle note is a black key."
        case .chords(let qualities): Self.tip(qualities[0])
        case .blackKeys: "The same shapes from a black key. Count the half steps once, then remember how it lies under your hand."
        case .written: "Notes stacked on lines only, or on spaces only, are a chord with its root lowest. Read the lowest, and check for sharps and flats."
        case .inversion(1): "C/E is a C chord with E lowest. On the staff the gap is at the top: the root is above it."
        case .inversion(2): "C/G is a C chord with G lowest. On the staff the gap is at the bottom: the root is above it."
        case .inversion: "C7/B♭: the 7th goes lowest, right below the root."
        case .inARow(2): "Play the first, then the second, in any way you like. Chords of one key often share a note: leave that finger where it is."
        case .inARow: "Look ahead: while you play one chord, find the next. They all belong to one key."
        case .busier: "Rows, sevenths and black keys come up more."
        }
    }

    private static func tip(_ quality: ChordQuality) -> String {
        switch quality {
        case .major: "Four half steps, then three."
        case .minor: "A small m. The middle note is a half step lower than in the major chord: three half steps, then four."
        case .diminished: "Shown by °. Two small gaps: three half steps, then three."
        case .augmented: "Shown by +. Two large gaps: four half steps, then four."
        case .dominant7: "A 7 adds a fourth note, a whole step below the octave. G7 leads home to C."
        case .major7: "maj7 adds the note a half step below the octave."
        case .minor7: "m7 is a minor chord with the note a whole step below the octave."
        case .halfDiminished7: "m7♭5: a diminished chord with the note a whole step below the octave."
        case .diminished7: "°7: three half steps between all of its notes."
        case .suspended4, .suspended2: "The middle note moves to a neighbour: up to the 4th for sus4, down to the 2nd for sus2. Without a 3rd it’s neither major nor minor."
        case .added9, .major6: "A major chord with one note more. add9 has the 2nd an octave up, 6 the note a whole step above the 5th."
        case .dominant9, .major9, .minor9: "A seventh chord with a 9th on top: the 2nd, an octave up. 9, maj9 and m9 grow out of 7, maj7 and m7."
        case .dominant7Suspended4, .minor6: "7sus4 is a 7 chord with the 4th in place of the 3rd. m6 is a minor chord with the note a whole step above the 5th."
        case .minorMajor7, .augmented7: "m(maj7): a minor chord with the note a half step below the octave. +7: a 7 chord with its 5th a half step higher."
        }
    }

    public var lesson: String? {
        switch self {
        case .roots: "chords.triads"
        case .chords([.minor]): "chords.majorMinor"
        case .chords(let qualities): qualities[0].group.lesson
        case .inversion: "chords.inversions"
        case .inARow(2): "chords.inKey"
        case .written: "chords.triads"
        case .blackKeys, .inARow, .busier: nil
        }
    }

    public var kind: Int {
        switch self {
        case .roots: 0
        case .chords(let qualities): 100 + ChordQuality.allCases.firstIndex(of: qualities[0])!
        case .blackKeys: 1
        case .written(let clef): clef == .treble ? 2 : 3
        case .inversion: 4
        case .inARow: 5
        case .busier: 6
        }
    }
}

public struct ChordStep: Sendable, Equatable {
    public let number: Int
    public let demand: ChordDemand
    public let change: ChordChange?

    public init(_ number: Int) {
        let step = Self.plan.step(number)
        self.number = max(1, number)
        demand = step.demand
        change = step.change
    }

    static var plan: EndlessPlan<ChordChange> {
        EndlessPlan(start: ChordDemand(), new: [
            .written(.treble), .inARow(2), .roots, .chords([.minor]), .written(.bass), .inARow(3), .inversion(1), .blackKeys, .inARow(4), .chords([.dominant7]),
            .inversion(2), .chords([.suspended4, .suspended2]), .chords([.diminished]), .chords([.minor7]), .chords([.major7]), .chords([.added9, .major6]), .inARow(6), .chords([.augmented]), .inversion(3), .busier,
            .chords([.halfDiminished7]), .chords([.dominant9, .major9, .minor9]), .inARow(8), .chords([.diminished7]), .chords([.dominant7Suspended4, .minor6]),
            .chords([.minorMajor7, .augmented7]),
        ]) { index, demand in index.isMultiple(of: 2) ? .busier : .inARow(demand.inARow + 2) }
    }

    public static func news(after: Int, through: Int) -> [ChordChange] { plan.news(after: after, through: through) }
}

/// One chord, shown by its symbol or written, or several in a row by their symbols. Made up for a step.
public struct ChordRowItem: QuizItem {
    public let step: Int
    public let chords: [ChordItem]
    public let news: [EndlessNews]

    init(step: Int, chords: [ChordItem], news: [EndlessNews] = []) {
        self.step = step
        self.chords = chords
        self.news = news
    }

    public static func == (a: ChordRowItem, b: ChordRowItem) -> Bool { a.step == b.step && a.chords == b.chords }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(step)
        hasher.combine(chords)
    }

    public var isRow: Bool { chords.count > 1 }

    public var pitch: SpelledPitch { chords[0].pitch }
    /// A chord by itself has Chord Identification's stats.
    public var statsKey: String { isRow ? "\(EndlessSettings.mode):row" : chords[0].statsKey }
    public var historyMode: String { EndlessSettings.mode }
    public var answerKeys: [Int] { chords[0].answerKeys }
    public var timedNoteCount: Int { chords.count }

    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer {
        isRow ? .chords(chords.map { Set($0.pitches.map { $0.midiNumber % 12 }) }) : chords[0].expectation(acceptAnyOctave: acceptAnyOctave)
    }

    /// How much of it was right at the first try, 0…1.
    public func share(isCorrect: Bool, mistakes: Int) -> Double {
        isCorrect ? 1 : isRow ? max(0, 1 - Double(mistakes) / Double(chords.count)) : 0
    }

    public var spokenName: String { chords.map(\.spokenName).joined(separator: ", ") }
}

extension ChordRowItem: HintingItem {
    /// "That was D. Am is A C E."
    public func hint(_ miss: Miss) -> String {
        guard isRow else { return chords[0].hint(miss) }
        let chord = chords[min(miss.position, chords.count - 1)]
        let played = SpelledPitch(midi: miss.key, preferring: chord.chord.root.accidental == .flat ? .flat : .sharp).pitchClassName
        return "That was \(played). \(chord.symbol) is \(chord.pitches.map(\.pitchClassName).joined(separator: " "))\(miss.isShown ? ": its keys are marked" : "")."
    }
}

extension PracticeSettings {
    public func nextChords(stats: StatsBook, excluding previous: ChordRowItem?, using rng: inout some RandomNumberGenerator) -> ChordRowItem {
        let level = stats.level(.chords), step = ChordStep(level.step), demand = step.demand
        let news = ChordStep.news(after: level.introduced, through: level.step)
        let shown = news.map(EndlessNews.init)
        let focus = Int.random(in: 0..<10, using: &rng) < (news.isEmpty ? 4 : 6) ? news.randomElement(using: &rng) ?? step.change : nil

        var isRow = demand.inARow > 1 && Double.random(in: 0..<1, using: &rng) < 0.35 + demand.busyness / 3
        switch focus {
        case .inARow: isRow = true
        case .busier, nil: break
        default: isRow = false
        }
        if isRow {
            var count = demand.inARow
            if case .inARow = focus {} else { count = Int.random(in: max(2, demand.inARow - 2)...demand.inARow, using: &rng) }
            var row = Self.row(count, demand: demand, using: &rng)
            for _ in 0..<10 where row == previous?.chords { row = Self.row(count, demand: demand, using: &rng) }
            return ChordRowItem(step: step.number, chords: row, news: shown)
        }

        var settings = ChordSettings()
        settings.qualities = Set(demand.qualities)
        settings.blackKeyRoots = demand.hasBlackRoots
        settings.inversions = demand.inversion > 0
        settings.clef = demand.clefs.count > 1 ? .grand : demand.clefs.first == .bass ? .bass : .treble
        // Symbols and written chords by turns: there are many more places on the staff to choose from.
        settings.presentations = !demand.clefs.isEmpty && Bool.random(using: &rng) ? [.staff] : [.symbol]
        if case .written(let clef) = focus {
            settings.presentations = [.staff]
            settings.clef = clef == .bass ? .bass : .treble
        }
        let all = settings.candidates().filter { $0.inversion <= demand.inversion && demand.roots.contains($0.chord.root.letter) }
        let wanted = all.filter { item in
            switch focus {
            case .chords(let qualities): qualities.contains(item.chord.quality) && item.inversion == 0
            case .blackKeys: item.chord.root.accidental != .natural
            case .inversion(let inversion): item.inversion == inversion
            case .roots: ![.c, .f, .g].contains(item.chord.root.letter)
            default: true
            }
        }
        let choices = (wanted.isEmpty ? all : wanted).map { ChordRowItem(step: step.number, chords: [$0], news: shown) }
        return WeightedSelector().select(from: choices, stats: stats, excluding: previous, using: &rng) ?? choices[0]
    }

    /// Chords of one major key, from its own and, when there are three or more, back to it.
    private static func row(_ count: Int, demand: ChordDemand, using rng: inout some RandomNumberGenerator) -> [ChordItem] {
        /// The key's chords by degree, with how often each comes up.
        func chords(_ key: KeySignature) -> [(triad: ChordItem?, seventh: ChordItem?, weight: Double)] {
            let qualities: [(ChordQuality, ChordQuality, Double)] = [(.major, .major7, 2), (.minor, .minor7, 2), (.minor, .minor7, 1), (.major, .major7, 3),
                                                                     (.major, .dominant7, 3), (.minor, .minor7, 2), (.diminished, .halfDiminished7, 0.5)]
            return qualities.enumerated().map { degree, entry in
                let letter = Letter(rawValue: (key.majorTonic.letter.rawValue + degree) % 7)!, root = PitchName(letter: letter, accidental: key.accidental(for: letter))
                func item(_ quality: ChordQuality) -> ChordItem? {
                    guard demand.qualities.contains(quality), demand.roots.contains(letter), demand.hasBlackRoots || root.accidental == .natural else { return nil }
                    return ChordSettings.symbolItem(SpelledChord(root: root, quality: quality), inversion: 0)
                }
                return (item(entry.0), item(entry.1), entry.2)
            }
        }
        let keys = (demand.hasBlackRoots ? -5...5 : -1...2).compactMap { KeySignature(fifths: $0) }.map(chords)
            .filter { $0[0].triad != nil && $0.count { $0.triad != nil } >= 3 }
        let key = keys.randomElement(using: &rng)!
        var degrees = [0]
        while degrees.count < count {
            if count > 2, degrees.count == count - 1 { degrees.append(0); break }
            // Not home just before the end, nor the same twice.
            let choices = key.indices.filter { key[$0].triad != nil && $0 != degrees.last && !($0 == 0 && degrees.count == count - 2) }
            var pick = Double.random(in: 0..<choices.reduce(0) { $0 + key[$1].weight }, using: &rng)
            degrees.append(choices.first { pick -= key[$0].weight; return pick < 0 } ?? choices[0])
        }
        return degrees.enumerated().map { index, degree in
            // It begins and ends on the plain chord.
            let isInside = index > 0 && index < count - 1
            if isInside, let seventh = key[degree].seventh, Double.random(in: 0..<1, using: &rng) < 0.4 + demand.busyness / 2 { return seventh }
            return key[degree].triad!
        }
    }
}

extension ChordQuality {
    /// "Diminished and augmented chords".
    static func title(_ qualities: [ChordQuality]) -> String {
        qualities == Group.ninths.qualities ? "Ninth chords" : qualities.map(\.title).joined(separator: " and ").capitalizedFirst + " chords"
    }
}

extension ChordQuality.Group {
    /// Whose cheat sheet helps.
    var lesson: String {
        switch self {
        case .triads: "chords.dimAug"
        case .sevenths: "chords.sevenths"
        case .suspended: "chords.suspended"
        case .added: "chords.added"
        case .ninths: "chords.ninths"
        case .rareSevenths: "chords.rareSevenths"
        }
    }
}
