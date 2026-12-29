/// Which hand plays a first tune. It stays in one place, a finger on each of five white keys.
public enum Hand: String, CaseIterable, Codable, Sendable {
    case right, left

    public var title: String { self == .right ? "Right Hand" : "Left Hand" }
    public var clef: Clef { self == .right ? .treble : .bass }

    /// The white keys under the hand, C to G unless it's somewhere else.
    public func keys(in position: HandPosition = .c) -> [Int] { position.pitches(self).map(\.midiNumber) }

    /// 1 is the thumb, in both hands. Nil outside the five keys.
    public func finger(on key: Int, in position: HandPosition = .c) -> Int? {
        keys(in: position).firstIndex(of: key).map { self == .right ? $0 + 1 : 5 - $0 }
    }
}

/// Which hands play, from one to both: the left hand first holds a note through each bar, and then a chord.
public enum TuneHands: String, CaseIterable, Codable, Sendable {
    case right, left, both, chords

    public var title: String {
        switch self {
        case .right: "Right Hand"
        case .left: "Left Hand"
        case .both: "Both Hands, Long Notes"
        case .chords: "Both Hands, Chords"
        }
    }

    /// For a narrow column.
    public var shortTitle: String {
        switch self {
        case .right, .left: title
        case .both: "Both Hands"
        case .chords: "With Chords"
        }
    }

    public var hands: [Hand] {
        switch self {
        case .right: [.right]
        case .left: [.left]
        case .both, .chords: [.right, .left]
        }
    }

    /// What to try once a tune goes well this way.
    public var next: TuneHands? {
        switch self {
        case .right, .left: .both
        case .both: .chords
        case .chords: nil
        }
    }
}

/// Where the hands lie: five white keys, named after the lowest. From C and G they're the start of a major scale, from D and A
/// of a minor one.
public enum HandPosition: String, CaseIterable, Sendable {
    case c, g, d, a

    public var title: String { "\(lowest.name) Position" }

    var lowest: Letter {
        switch self {
        case .c: .c
        case .g: .g
        case .d: .d
        case .a: .a
        }
    }

    var scale: Scale {
        Scale(tonic: PitchName(letter: lowest, accidental: .natural), type: self == .c || self == .g ? .major : .naturalMinor)
    }

    /// The five keys, low to high. The left hand is as near below the right one as the bass staff has room for.
    func pitches(_ hand: Hand) -> [SpelledPitch] {
        let octave = switch self {
        case .c, .d: hand == .right ? 4 : 3
        case .g, .a: hand == .right ? 4 : 2
        }
        return (0..<5).map { step in
            let index = lowest.rawValue + step
            return SpelledPitch(Letter(rawValue: index % 7)!, octave: octave + index / 7)
        }
    }

    /// "thumb on middle C", "little finger on the C below middle C".
    public func place(_ hand: Hand) -> String {
        let finger = hand == .right ? "thumb" : "little finger", key = pitches(hand)[0].midiNumber
        if key == 60 { return "\(finger) on middle C" }
        if key > 60 { return "\(finger) on the \(lowest.name) above middle C" }
        return "\(finger) on the \(60 - key > 12 ? "second " : "")\(lowest.name) below middle C"
    }
}

/// How many different notes the tunes have, or that the hand lies somewhere else than on C.
public enum TuneLevel: String, CaseIterable, Codable, Sendable {
    case threeNotes, fiveNotes, newPositions, all

    public var title: String {
        switch self {
        case .threeNotes: "Three Notes"
        case .fiveNotes: "Four or Five Notes"
        case .newPositions: "Other Hand Positions"
        case .all: "All Tunes"
        }
    }
}

/// A very short melody for one hand that doesn't move, with chords for the band. The melodies are traditional, or old enough to be
/// anyone's; `isOurs` are little pieces of our own.
public struct Tune: Identifiable, Sendable, Hashable {
    /// Also in the stats keys: don't rename.
    public let id: String
    public let title: String
    /// Notes and rests in order, filling the style's bars. The letter is nil for a rest.
    let line: [(letter: Letter?, symbol: RhythmSymbol)]
    /// One for each bar.
    public let chords: [SpelledChord]
    public let position: HandPosition
    /// What the band makes of it, and with that how many beats a bar has. Not a swung one: the eighths are even.
    public let style: BandStyle
    let isOurs: Bool

    /// `melody`: letters of the five keys, or `r` for a rest. Quarters unless followed by `'` (eighth), `.` (dotted quarter), `-` (half),
    /// `-.` (dotted half) or `=` (whole). `|` between bars is only for the reader. `chords`: a root for each bar, `m` for minor.
    init(_ id: String, _ title: String, _ melody: String, chords: String, in position: HandPosition = .c, style: BandStyle = .pop, isOurs: Bool = false) {
        self.position = position
        self.style = style
        self.isOurs = isOurs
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
    public var beatsPerBar: Int { style.beatsPerBar }
    public var level: TuneLevel { position != .c ? .newPositions : letters.count <= 3 ? .threeNotes : .fiveNotes }

    public static func tune(id: String) -> Tune? { all.first { $0.id == id } }

    /// Level by level, easiest first.
    public static let all: [Tune] = [
        Tune("upAndDown", "Up and Down", "C D E- | E D C- | C D E D | C=", chords: "C Am F C", isOurs: true),
        Tune("hotCrossBuns", "Hot Cross Buns", "E D C- | E D C- | C' C' C' C' D' D' D' D' | E D C-", chords: "C C F C"),
        Tune("auClair", "Au Clair de la Lune", "C C C D | E- D- | C E D D | C=", chords: "C G C C"),
        Tune("threeNoteWaltz", "Three-Note Waltz", "C D E | D-. | E D C | D-. | C D E | D C D | E- D | C-.",
             chords: "C G C G C G C C", style: .waltz, isOurs: true),
        Tune("mary", "Mary Had a Little Lamb", "E D C D | E E E- | D D D- | E G G- | E D C D | E E E E | D D E D | C=",
             chords: "C C G C C C G C"),
        Tune("cabbage", "Boil ’Em Cabbage Down", "E E E E | F F F F | E E E E | D D D- | E E E E | F F F F | E E D D | C=",
             chords: "C F C G C F C C"),
        Tune("largo", "New World Largo", "E. G' G- | E. D' C- | D E G. E' | D= | E. G' G- | E. D' C- | D E D. C' | C=",
             chords: "C C G G C C G C"),
        Tune("lightlyRow", "Lightly Row", "G E E- | F D D- | C D E F | G G G- | G E E- | F D D- | C E G G | C=",
             chords: "C G C C C G C C"),
        Tune("odeToJoy", "Ode to Joy", "E E F G | G F E D | C C D E | E. D' D- | E E F G | G F E D | C C D E | D. C' C-",
             chords: "C G C G C G C C"),
        Tune("jingleBells", "Jingle Bells", "E E E- | E E E- | E G C. D' | E= | F F F. F' | F E E E' E' | G G F D | C=",
             chords: "C C C C F C G C"),
        Tune("saints", "When the Saints", "r C E F | G= | r C E F | G= | r C E F | G- E- | C- E- | D= | "
                + "r E E D | C-. C | E- G- | F= | r- E F | G- E- | C- D- | C=",
             chords: "C C C C C C C G C C C F F C G C"),
        Tune("beachWalk", "Beach Walk", "E. D' C- | E. D' C- | F. E' D- | D= | E. F' G- | E. D' C- | D E F D | C=",
             chords: "C Am Dm G C Am G C", style: .bossa, isOurs: true),
        Tune("auntRhody", "Go Tell Aunt Rhody", "B- B A | G- G- | A- A- | C B A- | D- D C | B- B- | A G A B | G=",
             chords: "G G D Am G G D G", in: .g),
        Tune("cuckoo", "Cuckoo", "D B r | D B r | A G A | G-. | A A B | C- A | B B C | D- B | D B r | D B r | A G A | G-.",
             chords: "G G D G D D G G G G D G", in: .g, style: .waltz),
        Tune("eveningWalk", "Evening Walk", "D E F E | D- A- | G F E- | F= | D E F E | D- A- | G- E- | D=",
             chords: "Dm Dm C F Dm Dm C Dm", in: .d, isOurs: true),
        Tune("musicBox", "Music Box", "E- C | A-. | D- C | B-. | E- C | A- B | C- B | A-.",
             chords: "Am Am Dm E Am Am E Am", in: .a, style: .waltz, isOurs: true),
    ]
}

/// A tune with one hand or both: the notes in order, at any speed. Stats are per tune and hands (`firstTunes:mary-right`).
/// With both hands the left one holds the bar's chord, or its root, as far as it lies under the fingers: that hand doesn't move either.
public struct TuneItem: QuizItem {
    public static let mode = "firstTunes"

    public var tune: Tune
    public var hand: TuneHands

    public init(tune: Tune, hand: TuneHands) {
        self.tune = tune
        self.hand = hand
    }

    public var statsKey: String { "\(Self.mode):\(tune.id)-\(hand.rawValue)" }

    private var hasBothHands: Bool { hand.hands.count > 1 }

    /// In the order of the score: what starts together is side by side, the right hand first and then the left from below.
    public var pitches: [SpelledPitch] { score.events.flatMap { $0.notes.map(\.pitch) } }

    /// Indices into `pitches` of the notes that start together, in order.
    public var together: [[Int]] {
        var moments: [(start: Int, notes: [Int])] = []
        var note = 0
        for event in score.events {
            for _ in event.notes {
                if moments.last?.start == event.start { moments[moments.count - 1].notes.append(note) } else { moments.append((event.start, [note])) }
                note += 1
            }
        }
        return moments.map(\.notes)
    }

    /// The keys the hands lie on, low to high.
    public var keys: [Int] { hand.hands.flatMap { $0.keys(in: tune.position) }.sorted() }

    public func hand(on key: Int) -> Hand? { hand.hands.first { $0.finger(on: key, in: tune.position) != nil } }
    public func finger(on key: Int) -> Int? { hand(on: key)?.finger(on: key, in: tune.position) }

    /// What the left hand holds through a bar.
    private func held(_ chord: SpelledChord) -> [SpelledPitch] {
        let tones = tune.position.pitches(.left).filter { chord.contains($0.midiNumber) }
        if hand == .chords { return tones }
        return [tones.first { $0.midiNumber % 12 == chord.root.pitchClass } ?? tones[0]]
    }

    /// How each note went, given every key played so far: `.missed` when it took another try. `open` is what to play now.
    public func walk(_ played: [Int]) -> (marks: [PhraseItem.Mark?], open: [Int]) {
        PhraseItem.walk(played, moments: together, keys: pitches.map(\.midiNumber))
    }
    public var pitch: SpelledPitch { pitches[0] }
    public var timedNoteCount: Int { pitches.count }

    /// The hand lies still, so these are the very keys.
    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer {
        let keys = pitches.map(\.midiNumber)
        return hasBothHands ? .groups(together.map { $0.map { keys[$0] } }) : .sequence(keys, anyOctave: false)
    }

    /// From note to note: how long you look at a tune before starting is up to you.
    public func statsTime(responseTime: Duration, onsets: [ContinuousClock.Instant]) -> Duration? {
        guard let first = onsets.first, let last = onsets.last, onsets.count > 1 else { return responseTime / timedNoteCount }
        return first.duration(to: last) / (onsets.count - 1)
    }

    public var score: Score {
        var start = 0
        let lead = tune.position.pitches(hand.hands[0])
        var events = tune.line.map { letter, symbol in
            defer { start += symbol.ticks }
            return Score.Event(staff: 0, start: start, symbol: symbol,
                               notes: letter.map { letter in [Score.Note(lead.first { $0.letter == letter }!)] } ?? [])
        }
        if hasBothHands {
            let bar = tune.beatsPerBar == 3 ? RhythmSymbol(.half, dotted: true) : RhythmSymbol(.whole)
            events += tune.chords.enumerated().map { index, chord in
                Score.Event(staff: 1, start: index * bar.ticks, symbol: bar, notes: held(chord).map { Score.Note($0) })
            }
        }
        return Score(clefs: hand.hands.map(\.clef), key: .none, beatsPerBar: tune.beatsPerBar, barCount: tune.barCount, events: events)
    }

    /// The score's event that each note belongs to.
    public var noteEvents: [Int] { score.events.enumerated().flatMap { index, event in event.notes.map { _ in index } } }

    /// For playing with the band.
    public var moments: [KeyRun.Moment] {
        let keys = pitches.map(\.midiNumber), events = noteEvents, score = score
        return together.map { notes in
            KeyRun.Moment(beat: Score.beat(atTick: score.events[events[notes[0]]].start), notes: notes.map { keys[$0] })
        }
    }

    public var bandTune: BandTune {
        BandTune(scale: tune.position.scale, style: tune.style, chords: tune.chords)
    }

    /// The band joins in once the tune has been played without a slip. After a few tries it does anyway, so nobody waits for it for ever.
    public func isReadyForBand(_ stats: NoteStats?) -> Bool { (stats?.correct ?? 0) > 0 || (stats?.attempts ?? 0) >= 3 }
}

extension TuneItem: HintingItem {
    /// With both hands, the note nearest the key that slipped, which is most likely the hand it was.
    public func position(in judge: AnswerJudge) -> Int {
        let open = walk(judge.played).open, keys = pitches.map(\.midiNumber), last = judge.played.last ?? 0
        return open.min { abs(keys[$0] - last) < abs(keys[$1] - last) } ?? 0
    }

    public func hint(_ miss: Miss) -> String {
        let hint = NoteHint(pitches[min(miss.position, pitches.count - 1)], played: miss.key)
        return miss.isShown ? hint.answer(nil) : hint.onTheKeyboard(nil)
    }
}

/// First Tunes' settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct FirstTunesSettings: Codable, Sendable, Equatable {
    public var hand = TuneHands.right
    public var level = TuneLevel.all
    /// The next key is lit. Without, it's marked after two misses.
    public var lightsNextKey = true
    /// Finger numbers on the keys and over the notes.
    public var showsFingers = true
    /// The band's tempo: slow, as it's for hands that are new to this.
    public var bpm = 72
    public var bandVolume = 0.6
    /// The band gets a little faster when it goes well, and slower when it doesn't.
    public var tempoFollows = true

    public static let tempoRange = 50...120

    public init() {}

    public func candidates() -> [TuneItem] {
        Tune.all.filter { level == .all || $0.level == level }.map { TuneItem(tune: $0, hand: hand) }
    }

    private enum CodingKeys: String, CodingKey { case hand, level, lightsNextKey, showsFingers, bpm, bandVolume, tempoFollows }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = FirstTunesSettings()
        hand = (try? c.decodeIfPresent(TuneHands.self, forKey: .hand)) ?? d.hand
        level = (try? c.decodeIfPresent(TuneLevel.self, forKey: .level)) ?? d.level
        lightsNextKey = (try? c.decodeIfPresent(Bool.self, forKey: .lightsNextKey)) ?? d.lightsNextKey
        showsFingers = (try? c.decodeIfPresent(Bool.self, forKey: .showsFingers)) ?? d.showsFingers
        bpm = ((try? c.decodeIfPresent(Int.self, forKey: .bpm)) ?? d.bpm).clamped(to: Self.tempoRange)
        tempoFollows = (try? c.decodeIfPresent(Bool.self, forKey: .tempoFollows)) ?? d.tempoFollows
        bandVolume = ((try? c.decodeIfPresent(Double.self, forKey: .bandVolume)) ?? d.bandVolume).clamped(to: 0...1)
    }
}
