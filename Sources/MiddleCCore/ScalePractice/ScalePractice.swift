/// Scale Practice: a named, written scale, arpeggio or broken chord played up (and down) in one go, for the fingers rather than the memory.
/// Stats are keyed per scale (`scalePractice:Eb-major`, with `-arpeggio`, `-left` and so on after it), whatever the number of octaves; the
/// time kept is the unevenness.
public struct ScaleRunItem: QuizItem {
    public var scale: Scale
    public var figure: RunFigure
    public var hands: RunHands
    public var octaves: Int
    /// Up and back down, or only up.
    public var goesDown: Bool

    public init(scale: Scale, figure: RunFigure = .scale, hands: RunHands = .right, octaves: Int = 1, goesDown: Bool = true) {
        self.scale = scale
        self.figure = figure
        self.hands = figure.allowedHands.contains(hands) ? hands : .right
        // Broken chords reach a fifth past the top already, and the others are work enough.
        self.octaves = figure == .brokenChords || figure.isForOneHand ? 1 : octaves
        // Melodic minor comes down as natural minor, which is a scale of its own here. Three times each is long enough one way.
        self.goesDown = goesDown && figure != .repeated && !(figure.isScale && scale.type == .melodicMinor)
    }

    public static let statsPrefix = "scalePractice:"
    public static let mode = "scalePractice"

    public var statsKey: String { Self.statsKey(scale, figure: figure, hands: hands) }

    /// A scale with the right hand has no suffix: it's from before there was anything else.
    public static func statsKey(_ scale: Scale, figure: RunFigure = .scale, hands: RunHands = .right) -> String {
        "\(statsPrefix)\(scale.tonic.ascii)-\(scale.type.rawValue)" + (figure == .scale ? "" : "-\(figure.rawValue)")
            + (hands == .right ? "" : "-\(hands.rawValue)")
    }

    /// "E♭ major", "A minor arpeggio".
    public var name: String {
        let chord = "\(scale.tonic) \(scale.type.isMinorKey == true ? "minor" : "major")"
        return switch figure {
        case .scale: scale.name
        case .arpeggio: "\(chord) arpeggio"
        case .brokenChords: "\(chord) broken chords"
        case .thirds: "\(scale.name) in thirds"
        case .octaves: "\(scale.name) in octaves"
        case .repeated: "\(scale.name), repeated notes"
        }
    }

    // MARK: Notes

    /// The octave each hand begins in, chosen to keep ledger lines few.
    private var starts: (right: Int, left: Int) {
        let letter = scale.tonic.letter, isHigh = letter >= .f, isHighest = letter == .a || letter == .b
        // Another octave on top of these.
        if figure == .octaves { return (isHighest ? 3 : 4, letter >= .g ? 1 : 2) }
        switch (hands, octaves > 1) {
        case (.both, false) where figure == .brokenChords: return letter >= .e ? (3, 2) : (4, 3)
        case (.both, false): return isHighest ? (3, 2) : (4, 3)
        case (.both, true): return isHighest ? (3, 1) : isHigh ? (3, 2) : (4, 2)
        case (_, false): return (figure == .brokenChords && isHigh ? 3 : 4, isHigh ? 2 : 3)
        case (_, true): return (isHigh ? 3 : 4, isHighest ? 1 : 2)
        }
    }

    /// How far apart the hands are, with both.
    public var octavesApart: Int { starts.right - starts.left }

    /// The way up, from the tonic in an octave, or so many steps above it.
    private func written(from start: Int, offset: Int = 0) -> [SpelledPitch] {
        func note(_ step: Int, of degrees: [(name: PitchName, letters: Int)]) -> SpelledPitch {
            let degree = degrees[step % degrees.count]
            let tonic = scale.tonic.pitch(octave: start + step / degrees.count)
            return SpelledPitch(degree.name.letter, degree.name.accidental, octave: tonic.natural(offsetBy: degree.letters).octave)
        }
        let degrees = Array(zip(scale.notes ?? [], scale.type.letterSteps)).map { (name: $0, letters: $1) }
        guard !degrees.isEmpty else { return [] }
        if figure.isScale { return (0...octaves * degrees.count).map { note($0 + offset, of: degrees) } }
        let triad = [0, 2, 4].map { degrees[$0] }
        if figure == .arpeggio { return (0...octaves * 3).map { note($0, of: triad) } }
        return (0...octaves * 3).flatMap { root in (root..<root + 3).map { note($0, of: triad) } }
    }

    private var isLeft: Bool { hands == .left }
    public var clef: Clef { isLeft ? .bass : .treble }

    /// The way up, as written: the right hand's, unless the left plays alone.
    public var written: [SpelledPitch] { written(from: isLeft ? starts.left : starts.right) }
    /// The left hand's, with both.
    public var writtenBelow: [SpelledPitch]? { hands == .both ? written(from: starts.left) : nil }

    /// The upper note of each two in one hand.
    public var writtenAbove: [SpelledPitch]? {
        let start = isLeft ? starts.left : starts.right
        return switch figure {
        case .thirds: written(from: start, offset: 2)
        case .octaves: written(from: start + 1)
        default: nil
        }
    }

    /// The usual fingers for `written` and `writtenBelow`.
    public var fingers: [Int]? { RunFingering.fingers(figure, scale, isLeft: isLeft, octaves: octaves) }
    public var fingersBelow: [Int]? { hands == .both ? RunFingering.fingers(figure, scale, isLeft: true, octaves: octaves) : nil }

    public var fingersAbove: [Int]? { RunFingering.upperFingers(figure, scale, isLeft: isLeft) }

    /// Every note in the order it's played.
    public var pitches: [SpelledPitch] {
        let written = written
        return writtenIndices.map { written[$0] }
    }

    /// For each note played, which of the written ones it is.
    public var writtenIndices: [Int] {
        let top = written.count - 1
        return (0...top).flatMap { Array(repeating: $0, count: figure.times) } + (goesDown ? (0..<top).reversed() : [])
    }

    public var pitch: SpelledPitch { written[0] }

    // MARK: Judging

    /// In any octave, but without jumping between them. Both hands play what's written.
    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer {
        if let below = writtenBelow { return .groups(pairs(below, written)) }
        if let above = writtenAbove { return .groups(pairs(written, above)) }
        return .run(pitches.map(\.midiNumber))
    }

    private func pairs(_ below: [SpelledPitch], _ above: [SpelledPitch]) -> [[Int]] {
        writtenIndices.map { [below[$0].midiNumber, above[$0].midiNumber] }
    }

    /// Two keys at a time, with one hand or both.
    public var isPaired: Bool { hands == .both || figure.isDoubled
    }

    /// When each note was played, or each pair of notes: from the first of its keys. Nil when there are other keys in between.
    private func moments(_ onsets: [ContinuousClock.Instant]) -> [ContinuousClock.Instant]? {
        guard isPaired else { return onsets }
        guard onsets.count == 2 * writtenIndices.count else { return nil }
        return stride(from: 0, to: onsets.count, by: 2).map { onsets[$0] }
    }

    /// Of a run without a slip.
    public func evenness(_ onsets: [ContinuousClock.Instant]) -> Evenness? { moments(onsets).flatMap { Evenness(onsets: $0) } }

    /// How far one hand was behind the other on average, or one of two notes in the same hand.
    public func handGap(_ onsets: [ContinuousClock.Instant]) -> Duration? {
        guard isPaired, onsets.count == 2 * writtenIndices.count else { return nil }
        let gaps = stride(from: 0, to: onsets.count, by: 2).map { onsets[$0].duration(to: onsets[$0 + 1]).seconds }
        return .seconds(gaps.reduce(0, +) / Double(gaps.count))
    }

    /// Speed is up to the player; what counts is how even it is.
    public func statsTime(responseTime: Duration, onsets: [ContinuousClock.Instant]) -> Duration? {
        evenness(onsets).map { .seconds($0.unevenness) }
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
    public var figures: Set<RunFigure> = [.scale]
    public var hands: Set<RunHands> = [.right]
    /// The usual fingers over the notes.
    public var showsFingers = true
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

    public static let octaveChoices = 1...2

    public init() {}

    public var scales: [Scale] { scales(of: types) }

    private func scales(of types: Set<ScaleType>) -> [Scale] {
        ScaleType.allCases.filter(types.contains).flatMap { type in
            Scale.tonics(for: type).map { Scale(tonic: $0, type: type) }.filter { abs($0.accidentalCount) <= maxAccidentals }
        }
    }

    /// The keys whose chord is broken up: a minor key has one, whichever of its scales are chosen. Other scales have none.
    private var keys: [Scale] {
        let isMinor = Set(types.compactMap(\.isMinorKey))
        return scales(of: Set((isMinor.contains(false) ? [ScaleType.major] : []) + (isMinor.contains(true) ? [.naturalMinor] : [])))
    }

    public func candidates() -> [ScaleRunItem] {
        let hands = RunHands.allCases.filter(hands.contains)
        func items(_ figure: RunFigure, _ scales: [Scale]) -> [ScaleRunItem] {
            // Both hands is for later here: each by itself.
            let own = hands.filter(figure.allowedHands.contains), hands = own.isEmpty ? figure.allowedHands : own
            return hands.flatMap { hand in scales.map { ScaleRunItem(scale: $0, figure: figure, hands: hand, octaves: octaves, goesDown: goesDown) } }
        }
        let chosen = RunFigure.allCases.filter(figures.contains).flatMap { items($0, $0 == .scale ? scales : $0.isScale ? scales.filter { $0.type.isMinorKey != nil } : keys) }
        // Only broken chords, of scales without one.
        return chosen.isEmpty ? items(.scale, scales) : chosen
    }

    private enum CodingKeys: String, CodingKey {
        case types, figures, hands, showsFingers, maxAccidentals, octaves, goesDown, repeatsAfterMistakes, droneIsOn, drone, droneVolume
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = ScalePracticeSettings()
        let types = (try? c.decodeIfPresent([String].self, forKey: .types))?.compactMap(ScaleType.init(rawValue:))
        self.types = types.flatMap { $0.isEmpty ? nil : Set($0) } ?? d.types
        let figures = (try? c.decodeIfPresent([String].self, forKey: .figures))?.compactMap(RunFigure.init(rawValue:))
        self.figures = figures.flatMap { $0.isEmpty ? nil : Set($0) } ?? d.figures
        let hands = (try? c.decodeIfPresent([String].self, forKey: .hands))?.compactMap(RunHands.init(rawValue:))
        self.hands = hands.flatMap { $0.isEmpty ? nil : Set($0) } ?? d.hands
        showsFingers = (try? c.decodeIfPresent(Bool.self, forKey: .showsFingers)) ?? d.showsFingers
        maxAccidentals = (try c.decodeIfPresent(Int.self, forKey: .maxAccidentals) ?? d.maxAccidentals).clamped(to: ScaleSettings.accidentalChoices)
        octaves = (try c.decodeIfPresent(Int.self, forKey: .octaves) ?? d.octaves).clamped(to: Self.octaveChoices)
        goesDown = try c.decodeIfPresent(Bool.self, forKey: .goesDown) ?? d.goesDown
        repeatsAfterMistakes = try c.decodeIfPresent(Bool.self, forKey: .repeatsAfterMistakes) ?? d.repeatsAfterMistakes
        droneIsOn = try c.decodeIfPresent(Bool.self, forKey: .droneIsOn) ?? d.droneIsOn
        drone = (try? c.decodeIfPresent(DroneKind.self, forKey: .drone)) ?? d.drone
        droneVolume = (try c.decodeIfPresent(Double.self, forKey: .droneVolume) ?? d.droneVolume).clamped(to: 0...1)
    }
}
