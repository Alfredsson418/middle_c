/// Which hand plays a first tune. It stays in one place, a finger on each of five white keys from C.
public enum Hand: String, CaseIterable, Codable, Sendable {
    case right, left

    public var title: String { self == .right ? "Right Hand" : "Left Hand" }
    public var clef: Clef { self == .right ? .treble : .bass }
    /// The octave of the C where the hand starts: middle C, or the C below it.
    var octave: Int { self == .right ? 4 : 3 }

    /// The white keys under the hand, C to G.
    public var keys: [Int] { [Letter.c, .d, .e, .f, .g].map { SpelledPitch($0, octave: octave).midiNumber } }

    /// 1 is the thumb, in both hands. Nil outside the five keys.
    public func finger(on key: Int) -> Int? {
        keys.firstIndex(of: key).map { self == .right ? $0 + 1 : 5 - $0 }
    }
}

/// How many different notes the tunes have.
public enum TuneLevel: String, CaseIterable, Codable, Sendable {
    case threeNotes, fiveNotes, all

    public var title: String {
        switch self {
        case .threeNotes: "Three Notes"
        case .fiveNotes: "Four or Five Notes"
        case .all: "All Tunes"
        }
    }
}

/// A very short melody for one hand that doesn't move, with chords for the band. The melodies are traditional, or old enough to be
/// anyone's; the first is only an exercise.
public struct Tune: Identifiable, Sendable, Hashable {
    /// Also in the stats keys: don't rename.
    public let id: String
    public let title: String
    /// Notes and rests in order, filling 4/4 bars. The letter is nil for a rest.
    let line: [(letter: Letter?, symbol: RhythmSymbol)]
    /// One for each bar.
    public let chords: [SpelledChord]

    public static let beatsPerBar = 4

    /// `melody`: letters from C to G, or `r` for a rest. Quarters unless followed by `'` (eighth), `.` (dotted quarter), `-` (half),
    /// `-.` (dotted half) or `=` (whole). `|` between bars is only for the reader. `chords`: a root for each bar, `m` for minor.
    init(_ id: String, _ title: String, _ melody: String, chords: String) {
        self.id = id
        self.title = title
        line = melody.split(separator: " ").filter { $0 != "|" }.map { word in
            let isRest = word.first == "r"
            let symbol = switch word.dropFirst() {
            case "'": RhythmSymbol(.eighth, rest: isRest)
            case ".": RhythmSymbol(.quarter, dotted: true, rest: isRest)
            case "-": RhythmSymbol(.half, rest: isRest)
            case "-.": RhythmSymbol(.half, dotted: true, rest: isRest)
            case "=": RhythmSymbol(.whole, rest: isRest)
            default: RhythmSymbol(.quarter, rest: isRest)
            }
            return (isRest ? nil : Letter.allCases.first { $0.name == String(word.prefix(1)) }, symbol)
        }
        self.chords = chords.split(separator: " ").map { name in
            SpelledChord(root: PitchName(String(name.prefix(1)))!, quality: name.hasSuffix("m") ? .minor : .major)
        }
    }

    public static func == (a: Tune, b: Tune) -> Bool { a.id == b.id }
    public func hash(into hasher: inout Hasher) { hasher.combine(id) }

    public var barCount: Int { chords.count }
    var letters: Set<Letter> { Set(line.compactMap(\.letter)) }
    public var level: TuneLevel { letters.count <= 3 ? .threeNotes : .fiveNotes }

    public static func tune(id: String) -> Tune? { all.first { $0.id == id } }

    /// Easiest first.
    public static let all: [Tune] = [
        Tune("upAndDown", "Up and Down", "C D E- | E D C- | C D E D | C=", chords: "C Am F C"),
        Tune("hotCrossBuns", "Hot Cross Buns", "E D C- | E D C- | C' C' C' C' D' D' D' D' | E D C-", chords: "C C F C"),
        Tune("auClair", "Au Clair de la Lune", "C C C D | E- D- | C E D D | C=", chords: "C G C C"),
        Tune("mary", "Mary Had a Little Lamb", "E D C D | E E E- | D D D- | E G G- | E D C D | E E E E | D D E D | C=",
             chords: "C C G C C C G C"),
        Tune("lightlyRow", "Lightly Row", "G E E- | F D D- | C D E F | G G G- | G E E- | F D D- | C E G G | C=",
             chords: "C G C C C G C C"),
        Tune("odeToJoy", "Ode to Joy", "E E F G | G F E D | C C D E | E. D' D- | E E F G | G F E D | C C D E | D. C' C-",
             chords: "C G C G C G C C"),
        Tune("jingleBells", "Jingle Bells", "E E E- | E E E- | E G C. D' | E= | F F F. F' | F E E E' E' | G G F D | C=",
             chords: "C C C C F C G C"),
        Tune("saints", "When the Saints", "r C E F | G= | r C E F | G= | r C E F | G- E- | C- E- | D= | "
                + "r E E D | C-. C | E- G- | F= | r- E F | G- E- | C- D- | C=",
             chords: "C C C C C C C G C C C F F C G C"),
    ]
}

/// A tune with one hand: the notes in order, at any speed. Stats are per tune and hand (`firstTunes:mary-right`).
public struct TuneItem: QuizItem {
    public static let mode = "firstTunes"

    public var tune: Tune
    public var hand: Hand

    public init(tune: Tune, hand: Hand) {
        self.tune = tune
        self.hand = hand
    }

    public var statsKey: String { "\(Self.mode):\(tune.id)-\(hand.rawValue)" }

    public var pitches: [SpelledPitch] { tune.line.compactMap(\.letter).map { SpelledPitch($0, octave: hand.octave) } }
    public var pitch: SpelledPitch { pitches[0] }
    public var timedNoteCount: Int { pitches.count }

    /// The hand lies still, so these are the very keys.
    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer { .sequence(pitches.map(\.midiNumber), anyOctave: false) }

    /// From note to note: how long you look at a tune before starting is up to you.
    public func statsTime(responseTime: Duration, onsets: [ContinuousClock.Instant]) -> Duration? {
        guard let first = onsets.first, let last = onsets.last, onsets.count > 1 else { return responseTime / timedNoteCount }
        return first.duration(to: last) / (onsets.count - 1)
    }

    public var score: Score {
        var start = 0
        let events = tune.line.map { letter, symbol in
            defer { start += symbol.ticks }
            return Score.Event(staff: 0, start: start, symbol: symbol,
                               notes: letter.map { [Score.Note(SpelledPitch($0, octave: hand.octave))] } ?? [])
        }
        return Score(clefs: [hand.clef], key: .none, beatsPerBar: Tune.beatsPerBar, barCount: tune.barCount, events: events)
    }

    /// Indices of the notes among the score's events, which has rests too.
    public var noteEvents: [Int] { tune.line.indices.filter { tune.line[$0].letter != nil } }

    /// For playing with the band.
    public var moments: [KeyRun.Moment] {
        score.events.filter { !$0.isRest }.map { KeyRun.Moment(beat: Score.beat(atTick: $0.start), notes: $0.notes.map(\.pitch.midiNumber)) }
    }

    public var bandTune: BandTune {
        BandTune(scale: Scale(tonic: PitchName("C")!, type: .major), style: .pop, chords: tune.chords)
    }

    /// The band joins in once the tune has been played without a slip. After a few tries it does anyway, so nobody waits for it for ever.
    public func isReadyForBand(_ stats: NoteStats?) -> Bool { (stats?.correct ?? 0) > 0 || (stats?.attempts ?? 0) >= 3 }
}

extension TuneItem: HintingItem {
    public func hint(_ miss: Miss) -> String {
        let hint = NoteHint(pitches[min(miss.position, pitches.count - 1)], played: miss.key)
        return miss.isShown ? hint.answer(nil) : hint.onTheKeyboard(nil)
    }
}

/// First Tunes' settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct FirstTunesSettings: Codable, Sendable, Equatable {
    public var hand = Hand.right
    public var level = TuneLevel.all
    /// The next key is lit. Without, it's marked after two misses.
    public var lightsNextKey = true
    /// Finger numbers on the keys and over the notes.
    public var showsFingers = true
    /// The band's tempo: slow, as it's for hands that are new to this.
    public var bpm = 72
    public var bandVolume = 0.6

    public static let tempoRange = 50...120

    public init() {}

    public func candidates() -> [TuneItem] {
        Tune.all.filter { level == .all || $0.level == level }.map { TuneItem(tune: $0, hand: hand) }
    }

    private enum CodingKeys: String, CodingKey { case hand, level, lightsNextKey, showsFingers, bpm, bandVolume }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = FirstTunesSettings()
        hand = (try? c.decodeIfPresent(Hand.self, forKey: .hand)) ?? d.hand
        level = (try? c.decodeIfPresent(TuneLevel.self, forKey: .level)) ?? d.level
        lightsNextKey = (try? c.decodeIfPresent(Bool.self, forKey: .lightsNextKey)) ?? d.lightsNextKey
        showsFingers = (try? c.decodeIfPresent(Bool.self, forKey: .showsFingers)) ?? d.showsFingers
        bpm = ((try? c.decodeIfPresent(Int.self, forKey: .bpm)) ?? d.bpm).clamped(to: Self.tempoRange)
        bandVolume = ((try? c.decodeIfPresent(Double.self, forKey: .bandVolume)) ?? d.bandVolume).clamped(to: 0...1)
    }
}
