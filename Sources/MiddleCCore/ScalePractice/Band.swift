/// How the band plays while you improvise.
public enum BandStyle: String, CaseIterable, Codable, Sendable {
    case pop, blues, swing, lofi, waltz, bossa

    public var title: String {
        switch self {
        case .pop: "Pop"
        case .blues: "Blues"
        case .swing: "Swing"
        case .lofi: "Lo-Fi"
        case .waltz: "Waltz"
        case .bossa: "Bossa Nova"
        }
    }

    /// The tempo it's set to when it's chosen.
    public var usualTempo: Int {
        switch self {
        case .pop: 96
        case .blues: 88
        case .swing: 120
        case .lofi: 72
        case .waltz: 108
        case .bossa: 116
        }
    }

    public var beatsPerBar: Int { self == .waltz ? 3 : 4 }

    /// How long a phrase and its answer get in call and response, in beats: a bar, or two short ones.
    public var phraseBeats: Int { self == .waltz ? 6 : 4 }

    /// Chords of three notes instead of four.
    var usesTriads: Bool { self == .pop || self == .waltz }

    /// Where the "and" of a beat falls: halfway is straight, two thirds is a shuffle.
    var offbeat: Double {
        switch self {
        case .pop, .waltz, .bossa: 0.5
        case .blues, .swing: RhythmFeel.swing.offbeat
        case .lofi: 0.57
        }
    }
}

public enum BandPart: CaseIterable, Sendable {
    case drums, bass, chords
    /// Phrases to play back, in call and response.
    case lead

    /// What plays all the time.
    public static let accompaniment: [BandPart] = [.drums, .bass, .chords]
}

/// One note of the band's, in quarter-note beats from the start of the form.
public struct BandNote: Sendable, Equatable {
    public var part: BandPart
    public var beat: Double
    /// In beats. Drums ring out by themselves, so theirs means nothing.
    public var length: Double
    public var note: Int
    public var velocity: Int
}

/// What the band plays over a scale: a chord for every bar, repeated for as long as you like. The chords are built from the
/// scale's own notes, so anything in the scale fits; only a blues over a blues or pentatonic scale has the usual
/// dominant sevenths, whose major 3rds rub against the scale as they should.
public struct BandTune: Sendable, Equatable {
    public let scale: Scale
    public let style: BandStyle
    /// One for each bar.
    public let chords: [SpelledChord]
    /// Played on top, by a part of its own.
    public var melody: [BandNote] = []
    /// Off when the player has the chords.
    public var hasChords = true

    public init(scale: Scale, style: BandStyle) {
        self.scale = scale
        self.style = style
        chords = Self.degrees(scale.type, style).map { degree in
            Self.chord(on: degree, of: scale, style: style)
        }
    }

    /// Chords of your own: for a melody that has some already.
    public init(scale: Scale, style: BandStyle, chords: [SpelledChord]) {
        precondition(!chords.isEmpty, "at least a bar")
        self.scale = scale
        self.style = style
        self.chords = chords
    }

    public var beatsPerBar: Int { style.beatsPerBar }
    public var beats: Int { chords.count * beatsPerBar }

    /// Which bar a beat is in, going round and round.
    public func bar(atBeat beat: Double) -> Int {
        let bar = Int((beat / Double(beatsPerBar)).rounded(.down)) % chords.count
        return bar < 0 ? bar + chords.count : bar
    }

    // MARK: Chords

    /// Scale degrees from 1, one for each bar.
    private static func degrees(_ type: ScaleType, _ style: BandStyle) -> [Int] {
        if style == .blues {
            // Twelve bars. Phrygian's 5 and Lydian's 4 are diminished chords, so a neighbour stands in.
            let four = type == .lydian ? 2 : 4, five = type == .phrygian ? 2 : 5
            return [1, 1, 1, 1, four, four, 1, 1, five, four, 1, five]
        }
        return switch type {
        case .major, .majorPentatonic: style.usesTriads ? [1, 5, 6, 4] : [1, 6, 2, 5]
        case .naturalMinor, .minorPentatonic, .blues: style.usesTriads ? [1, 6, 3, 7] : [1, 4, 6, 5]
        case .harmonicMinor: style.usesTriads ? [1, 6, 4, 5] : [1, 6, 2, 5]
        case .dorian: style.usesTriads ? [1, 7, 4, 1] : [1, 4, 1, 4]
        case .phrygian: style.usesTriads ? [1, 2, 3, 2] : [1, 2, 1, 2]
        case .lydian: style.usesTriads ? [1, 2, 3, 2] : [1, 2, 1, 2]
        case .mixolydian: style.usesTriads ? [1, 7, 4, 1] : [1, 5, 7, 4]
        }
    }

    /// The seven-note scale its chords are stacked from.
    private static func parent(_ type: ScaleType) -> ScaleType {
        switch type {
        case .majorPentatonic: .major
        case .minorPentatonic, .blues: .naturalMinor
        default: type
        }
    }

    private static func chord(on degree: Int, of scale: Scale, style: BandStyle) -> SpelledChord {
        let steps = parent(scale.type).semitones
        let index = degree - 1
        let root = rootName(letters: index, semitones: steps[index], above: scale.tonic)
        if style == .blues, scale.type.family == .pentatonicBlues { return SpelledChord(root: root, quality: .dominant7) }
        // Every other note of the scale from the root up.
        let tones = (0..<4).map { (steps[(index + 2 * $0) % 7] - steps[index] + 12) % 12 }
        func quality(_ count: Int) -> ChordQuality? {
            let stack = Array(tones.prefix(count))
            return (ChordQuality.triads + ChordQuality.sevenths).first { $0.template.tones.map(\.semitones) == stack }
        }
        // A minor chord with a major 7th has no place among the qualities: its triad does as well.
        let found = style.usesTriads ? quality(3) : quality(4) ?? quality(3)
        return SpelledChord(root: root, quality: found ?? .major)
    }

    /// Spelled by its letter, or as the plainer key when that would take a double sharp or flat.
    private static func rootName(letters: Int, semitones: Int, above tonic: PitchName) -> PitchName {
        let letter = Letter(rawValue: (tonic.letter.rawValue + letters) % 7)!
        let pitchClass = (tonic.pitchClass + semitones) % 12
        let offset = (pitchClass - letter.semitone + 18) % 12 - 6
        if let accidental = Accidental(rawValue: offset) { return PitchName(letter: letter, accidental: accidental) }
        let plain = SpelledPitch(midi: 60 + pitchClass, preferring: tonic.accidental == .flat ? .flat : .sharp)
        return PitchName(letter: plain.letter, accidental: plain.accidental)
    }

    // MARK: What each part plays

    public var parts: [BandPart] {
        BandPart.accompaniment.filter { $0 != .chords || hasChords } + (melody.isEmpty ? [] : [.lead])
    }

    /// Every note of the form, in order.
    public var notes: [BandNote] {
        let patterns = Patterns(style)
        var all = melody
        for (bar, chord) in chords.enumerated() {
            let start = Double(bar * beatsPerBar)
            let isLast = bar == chords.count - 1
            for (piece, row) in isLast ? patterns.lastBarDrums : patterns.drums[bar % patterns.drums.count] {
                for (step, velocity) in Self.hits(row) {
                    all.append(BandNote(part: .drums, beat: start + beat(ofStep: step), length: 0.25, note: piece.note, velocity: velocity))
                }
            }
            for (step, length, tone) in patterns.bass {
                all.append(BandNote(part: .bass, beat: start + beat(ofStep: step), length: length, note: Self.bassNote(tone, of: chord),
                                    velocity: step == 0 ? 96 : 84))
            }
            for (step, length) in hasChords ? patterns.comping : [] {
                for note in Self.voicing(of: chord) {
                    all.append(BandNote(part: .chords, beat: start + beat(ofStep: step), length: length, note: note, velocity: step == 0 ? 72 : 62))
                }
            }
        }
        return all.sorted { $0.beat < $1.beat }
    }

    /// A bar of stick clicks to come in on.
    public var countIn: [BandNote] {
        (0..<beatsPerBar).map {
            BandNote(part: .drums, beat: Double($0), length: 0.25, note: DrumPiece.sideStick.note, velocity: $0 == 0 ? 110 : 90)
        }
    }

    /// The beat of a sixteenth step of the bar, swung.
    private func beat(ofStep step: Int) -> Double {
        let within = [0, style.offbeat / 2, style.offbeat, (1 + style.offbeat) / 2]
        return Double(step / 4) + within[step % 4]
    }

    /// "X" is loud, "x" normal and "o" soft.
    private static func hits(_ row: String) -> [(step: Int, velocity: Int)] {
        row.filter { $0 != " " }.enumerated().compactMap { step, mark in
            switch mark {
            case "X": (step, 104)
            case "x": (step, 84)
            case "o": (step, 52)
            default: nil
            }
        }
    }

    enum BassTone { case root, third, fifth, octave }

    /// From F1 up: below the chords and the player's hands.
    private static func bassNote(_ tone: BassTone, of chord: SpelledChord) -> Int {
        let root = 29 + (chord.root.pitchClass - 5 + 12) % 12
        let tones = chord.quality.template.tones.map(\.semitones)
        return switch tone {
        case .root: root
        case .third: root + tones[1]
        case .fifth: root + tones[2]
        case .octave: root + 12
        }
    }

    /// The chord's notes between E3 and E♭4, so it moves as little as possible from bar to bar.
    static func voicing(of chord: SpelledChord) -> [Int] {
        chord.pitchClasses.map { 52 + ($0 - 4 + 12) % 12 }.sorted()
    }

    /// A bar of sixteenths for each part. Lengths are in beats.
    private struct Patterns {
        /// One or two bars that take turns.
        var drums: [[(DrumPiece, String)]]
        var lastBarDrums: [(DrumPiece, String)]
        var bass: [(Int, Double, BassTone)]
        var comping: [(Int, Double)]

        init(_ style: BandStyle) {
            switch style {
            case .pop:
                drums = [[(.closedHat, "x.o. x.o. x.o. x.o."), (.snare, ".... X... .... X..."), (.kick, "X... ..x. x... ....")]]
                lastBarDrums = [(.closedHat, "x.o. x.o. x.o. ...."), (.snare, ".... X... .... X.xx"), (.kick, "X... ..x. x... ....")]
                bass = [(0, 1.4, .root), (6, 0.4, .root), (8, 1.4, .root), (14, 0.4, .fifth)]
                comping = [(0, 1.4), (6, 0.9), (10, 1.3)]
            case .blues:
                drums = [[(.ride, "x.o. x.o. x.o. x.o."), (.snare, ".... X... .... X..."), (.kick, "X... .... X... ....")]]
                lastBarDrums = [(.ride, "x.o. x.o. x... ...."), (.snare, ".... X... ..x. X.x."), (.kick, "X... .... X... ....")]
                bass = [(0, 0.9, .root), (4, 0.9, .third), (8, 0.9, .fifth), (12, 0.9, .octave)]
                comping = [(0, 0.6), (6, 0.3), (8, 0.6), (14, 0.3)]
            case .swing:
                // Long, long-short on the ride, the foot's hi-hat on 2 and 4, and a bass that walks.
                drums = [[(.ride, "x... X.o. x... X.o."), (.closedHat, ".... x... .... x..."), (.kick, "o... o... o... o...")]]
                lastBarDrums = [(.ride, "x... X.o. x... X..."), (.closedHat, ".... x... .... x..."), (.snare, ".... .... ..o. ..x."),
                                (.kick, "o... o... o... o...")]
                bass = [(0, 0.9, .root), (4, 0.9, .third), (8, 0.9, .fifth), (12, 0.9, .third)]
                comping = [(0, 1.2), (6, 0.4)]
            case .lofi:
                drums = [[(.closedHat, "o.o. o.oo o.o. o.o."), (.sideStick, ".... x... .... x..."), (.kick, "x... ...x ..x. ....")]]
                lastBarDrums = [(.closedHat, "o.o. o.oo o.o. ...."), (.openHat, ".... .... .... ..o."), (.sideStick, ".... x... .... x..."),
                                (.kick, "x... ...x ..x. ....")]
                bass = [(0, 1.6, .root), (7, 0.4, .root), (10, 1.2, .fifth)]
                comping = [(0, 2.3), (10, 1.3)]
            case .waltz:
                drums = [[(.kick, "X... .... ...."), (.closedHat, ".... x... x..."), (.snare, ".... o... o...")]]
                lastBarDrums = [(.kick, "X... .... ...."), (.closedHat, ".... x... ...."), (.snare, ".... o... x.x.")]
                bass = [(0, 1.8, .root)]
                comping = [(4, 0.7), (8, 0.7)]
            case .bossa:
                // The stick's pattern takes two bars; bass and kick go in the same rhythm under it.
                let hat = (DrumPiece.closedHat, "x.o. x.o. x.o. x.o."), kick = (DrumPiece.kick, "x... ..o. x... ..o.")
                drums = [[hat, kick, (.sideStick, "x... ..x. .... x...")], [hat, kick, (.sideStick, ".... x... ..x. ....")]]
                lastBarDrums = [hat, kick, (.sideStick, ".... x... ..x. ..x.")]
                bass = [(0, 1.4, .root), (6, 0.4, .fifth), (8, 1.4, .fifth), (14, 0.4, .root)]
                comping = [(0, 0.9), (4, 0.4), (10, 0.9), (14, 0.4)]
            }
        }
    }
}

extension SpelledChord {
    /// Its notes in any octave, root first.
    public var pitchClasses: [Int] { quality.template.tones.map { (root.pitchClass + $0.semitones) % 12 } }

    public func contains(_ note: Int) -> Bool { pitchClasses.contains((note % 12 + 12) % 12) }
}

/// The band's settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct BandSettings: Codable, Sendable, Equatable {
    public private(set) var style: BandStyle = .pop
    public var bpm = BandStyle.pop.usualTempo
    /// 0…1.
    public var volume = 0.6

    public static let tempoRange = 60...160

    public init() {}

    /// Another style, at the tempo that suits it.
    public mutating func choose(_ new: BandStyle) {
        guard new != style else { return }
        style = new
        bpm = new.usualTempo
    }

    private enum CodingKeys: String, CodingKey { case style, bpm, volume }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = BandSettings()
        style = (try? c.decodeIfPresent(BandStyle.self, forKey: .style)) ?? d.style
        bpm = ((try? c.decodeIfPresent(Int.self, forKey: .bpm)) ?? style.usualTempo).clamped(to: Self.tempoRange)
        volume = ((try? c.decodeIfPresent(Double.self, forKey: .volume)) ?? d.volume).clamped(to: 0...1)
    }
}
