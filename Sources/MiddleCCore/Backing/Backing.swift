/// Which backings to play, from the fewest chords up.
public enum BackingLevel: String, CaseIterable, Codable, Sendable {
    case twoChords, fourChords, cadences, sevenths, borrowed, changingKey, tunes, all

    public var title: String {
        switch self {
        case .twoChords: "Two or Three Chords"
        case .fourChords: "Four Chords"
        case .cadences: "Cadences"
        case .sevenths: "Seventh Chords"
        case .borrowed: "Chords from Outside the Key"
        case .changingKey: "Changing Key"
        case .tunes: "Behind a Tune"
        case .all: "All Backings"
        }
    }
}

/// Chords for the player, a bar each, under a melody the band plays. The band leaves the chords out.
public struct Backing: Identifiable, Sendable, Hashable {
    /// Also in the stats keys: don't rename.
    public let id: String
    public let title: String
    public let level: BackingLevel
    /// The chords, the style, and the melody on top.
    public let bandTune: BandTune

    /// `chords`: symbols as they're usually written, "C Am7 G7 Cmaj7", one for each bar.
    init(_ id: String, _ title: String, _ level: BackingLevel, chords: String, in scale: String, style: BandStyle) {
        self.id = id
        self.title = title
        self.level = level
        let isMinor = scale.hasSuffix("m")
        var tune = BandTune(scale: Scale(tonic: PitchName(isMinor ? String(scale.dropLast()) : scale)!, type: isMinor ? .naturalMinor : .major), style: style,
                            chords: chords.split(separator: " ").map { Self.chord(String($0)) })
        tune.hasChords = false
        tune.melody = Self.line(over: tune)
        bandTune = tune
    }

    init(_ tune: Tune) {
        id = tune.id
        title = tune.title
        level = .tunes
        let item = TuneItem(tune: tune, hand: .right)
        var own = item.bandTune
        own.hasChords = false
        let score = item.score
        // An octave up, to leave the middle of the keyboard to the player.
        own.melody = score.events.flatMap { event in
            event.notes.map { note in
                BandNote(part: .lead, beat: Score.beat(atTick: event.start), length: Score.beat(atTick: event.symbol.ticks) * 0.95,
                         note: note.pitch.midiNumber + 12, velocity: 92)
            }
        }
        bandTune = own
    }

    public var chords: [SpelledChord] { bandTune.chords }

    public static func == (a: Backing, b: Backing) -> Bool { a.id == b.id }
    public func hash(into hasher: inout Hasher) { hasher.combine(id) }

    private static func chord(_ symbol: String) -> SpelledChord {
        let root = symbol.dropFirst().first == "b" || symbol.dropFirst().first == "#" ? symbol.prefix(2) : symbol.prefix(1)
        return SpelledChord(root: PitchName(String(root))!, quality: ChordQuality.allCases.first { $0.symbolSuffix == symbol.dropFirst(root.count) }!)
    }

    /// A simple melody of our own: notes of each chord, in two rhythms that take turns, ending on a long root.
    private static func line(over tune: BandTune) -> [BandNote] {
        let half = tune.style.offbeat
        let rhythms: [[(beat: Double, length: Double, tone: Int)]] = tune.beatsPerBar == 3
            ? [[(0, 1.9, 2), (2, 0.9, 1)], [(0, 0.9, 1), (1, 0.9, 2), (2, 0.9, 0)]]
            : [[(0, 1.4, 2), (1 + half, 0.4, 1), (2, 1.8, 0)], [(0, 0.9, 1), (1, 0.9, 2), (2, 0.9 + half, 1), (3 + half, 0.4, 0)]]
        return tune.chords.enumerated().flatMap { bar, chord in
            // From G4 to F♯5: above the player's chords, and never far from the last note.
            let tones = chord.pitchClasses.prefix(3).map { 67 + ($0 - 7 + 12) % 12 }
            let isLast = bar == tune.chords.count - 1
            let notes = isLast ? [(beat: 0.0, length: Double(tune.beatsPerBar) - 1, tone: 0)] : rhythms[bar % 2]
            return notes.map {
                BandNote(part: .lead, beat: Double(bar * tune.beatsPerBar) + $0.beat, length: $0.length, note: tones[$0.tone], velocity: $0.beat == 0 ? 92 : 84)
            }
        }
    }

    public static func backing(id: String) -> Backing? { all.first { $0.id == id } }

    /// Level by level, easiest first. Chord progressions are anyone's; the melodies over them are ours.
    public static let all: [Backing] = [
        Backing("backAndForth", "Back and Forth", .twoChords, chords: "C C F F C C F C", in: "C", style: .pop),
        Backing("twoChordWaltz", "Two-Chord Waltz", .twoChords, chords: "C C G G C G C C", in: "C", style: .waltz),
        Backing("minorSway", "Minor Sway", .twoChords, chords: "Am Am Dm Dm Am Dm Am Am", in: "Am", style: .lofi),
        Backing("thereAndBack", "There and Back", .twoChords, chords: "C F G C C F G C", in: "C", style: .pop),
        Backing("oneFiveSixFour", "One Five Six Four", .fourChords, chords: "C G Am F C G F C", in: "C", style: .pop),
        Backing("fromMinor", "Starting on Minor", .fourChords, chords: "Am F C G Am F G Am", in: "Am", style: .pop),
        Backing("inG", "Four Chords in G", .fourChords, chords: "G D Em C G D C G", in: "G", style: .pop),
        Backing("bossaTurn", "Bossa Turnaround", .fourChords, chords: "C Am Dm G C Am G C", in: "C", style: .bossa),
        Backing("inF", "Waltz in F", .fourChords, chords: "F Dm Bb C F Bb C F", in: "F", style: .waltz),
        Backing("questionAnswer", "Question and Answer", .cadences, chords: "D G D A D G A D", in: "D", style: .pop),
        Backing("surpriseEnding", "Surprise Ending", .cadences, chords: "C F G Am F C G C", in: "C", style: .waltz),
        Backing("softLanding", "Soft Landing", .cadences, chords: "F Bb C F Dm Bb Bb F", in: "F", style: .lofi),
        Backing("minorHome", "Home in Minor", .cadences, chords: "Am Dm E Am F Dm E Am", in: "Am", style: .bossa),
        Backing("twoFiveOne", "Two Five One", .sevenths, chords: "Dm7 G7 Cmaj7 Cmaj7 Dm7 G7 Cmaj7 Cmaj7", in: "C", style: .bossa),
        Backing("swingHome", "Swinging Home", .sevenths, chords: "Cmaj7 Am7 Dm7 G7 Em7 Am7 Dm7 Cmaj7", in: "C", style: .swing),
        Backing("slowCircle", "Slow Circle", .sevenths, chords: "Am7 Dm7 G7 Cmaj7 Fmaj7 Dm7 Em7 Am7", in: "Am", style: .lofi),
        Backing("twelveBars", "Twelve-Bar Blues", .sevenths, chords: "C7 C7 C7 C7 F7 F7 C7 C7 G7 F7 C7 C7", in: "C", style: .blues),
        Backing("pushToFive", "A Push to Five", .borrowed, chords: "C Am D7 G7 C F G7 C", in: "C", style: .pop),
        Backing("chainOfSevenths", "Chain of Sevenths", .borrowed, chords: "E7 A7 D7 G7 C A7 D7 G7 C F G7 C", in: "C", style: .swing),
        Backing("minorDetour", "Minor Detour", .borrowed, chords: "G B7 Em Em C A7 D7 G", in: "G", style: .waltz),
        Backing("detourToFour", "Detour to Four", .borrowed, chords: "F F7 Bb D7 Gm C7 F F", in: "F", style: .bossa),
        Backing("upAFifth", "Up a Fifth", .changingKey, chords: "C F G C C Am D7 G Em C D7 G G7 F G7 C", in: "C", style: .pop),
        Backing("minorAndBack", "To Minor and Back", .changingKey, chords: "C F G C E7 Am Dm E7 Am Am F C Dm G7 C C", in: "C", style: .waltz),
        Backing("aStepUp", "A Step Up", .changingKey, chords: "C Am F G C Am F A7 D Bm G A7 D G A7 D", in: "C", style: .pop),
    ] + ["mary", "lightlyRow", "odeToJoy", "auntRhody", "saints", "cuckoo", "musicBox"].map { Backing(Tune.tune(id: $0)!) }
}

/// Where the hand plays the chords that are shown. Any other place on the keyboard counts just as well.
public enum BackingShape: String, CaseIterable, Codable, Sendable {
    /// The root lowest: every chord has the same shape, and the hand jumps.
    case rootPosition
    /// Whatever way up is nearest, so the hand hardly moves.
    case close

    public var title: String {
        switch self {
        case .rootPosition: "Root Lowest"
        case .close: "Close Together"
        }
    }
}

extension SpelledChord {
    /// Its keys around the C below middle C and up.
    public func keys(_ shape: BackingShape) -> [Int] {
        switch shape {
        // From G3 to F♯4, which leaves the band's bass alone.
        case .rootPosition: quality.tones.map { 55 + (root.pitchClass - 7 + 12) % 12 + $0.semitones }
        case .close: BandTune.voicing(of: self)
        }
    }

    /// "C E G", spelled for the root.
    public var noteNames: String {
        (notes?.map(\.description) ?? pitchClasses.map { SpelledPitch(midi: 60 + $0).pitchClassName }).joined(separator: " ")
    }
}

/// A backing played through, chord by chord and at any speed. Stats are per backing (`backing:twelveBars`).
public struct BackingItem: QuizItem {
    public static let mode = "backing"

    public var backing: Backing

    public init(_ backing: Backing) { self.backing = backing }

    public var statsKey: String { "\(Self.mode):\(backing.id)" }
    public var pitch: SpelledPitch { SpelledPitch(midi: backing.chords[0].keys(.rootPosition)[0]) }
    public var timedNoteCount: Int { backing.chords.count }
    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer { .chords(backing.chords.map { Set($0.pitchClasses) }) }

    /// From the first key to the last chord, per change. With the band the speed isn't the player's, so there's none.
    public func statsTime(responseTime: Duration, onsets: [ContinuousClock.Instant]) -> Duration? {
        guard let first = onsets.first, let last = onsets.last, onsets.count > 1 else { return nil }
        return first.duration(to: last) / max(1, backing.chords.count - 1)
    }

    /// As for a tune: once it's been played through, or after a few tries.
    public func isReadyForBand(_ stats: NoteStats?) -> Bool { (stats?.correct ?? 0) > 0 || (stats?.attempts ?? 0) >= 3 }
}

extension BackingItem: HintingItem {
    /// "That was D. Am is A C E."
    public func hint(_ miss: Miss) -> String {
        let chord = backing.chords[min(miss.position, backing.chords.count - 1)]
        let played = SpelledPitch(midi: miss.key, preferring: chord.root.accidental == .flat ? .flat : .sharp).pitchClassName
        return "That was \(played). \(chord.symbol) is \(chord.noteNames)\(miss.isShown ? ": its keys are marked" : "")."
    }
}

/// One time through a backing with the band. A chord can be played any way in its bar: held, broken, or in a rhythm of your own.
/// What counts is that all its notes come, and nothing else.
public struct BackingRun: Sendable, Equatable {
    public enum Mark: Sendable, Equatable {
        /// Every note of the chord, there on the first beat or later in the bar.
        case full(onTheBeat: Bool)
        case partly
        case none

        public var isFull: Bool { if case .full = self { true } else { false } }
    }

    public let chords: [SpelledChord]
    /// When the player is expected on each beat: the band's, moved by their calibration.
    public let grid: BeatGrid
    private let beatsPerBar: Int
    private let tolerance: Duration
    /// One per bar; nil while there's still time.
    public private(set) var marks: [Mark?]
    /// Keys that aren't in the bar's chord.
    public private(set) var extras = 0
    public private(set) var hasPlayed = false
    private var held: Set<Int>
    private var bar = -1
    private var found: Set<Int> = []
    private var completedOnTheBeat = false

    /// A chord may come this much before its bar, in beats.
    static let early = 0.5

    /// `held`: keys still down from the round before.
    public init(_ backing: Backing, grid: BeatGrid, tolerance: Duration, calibration: Duration = .zero, held: Set<Int> = []) {
        chords = backing.chords
        beatsPerBar = backing.bandTune.beatsPerBar
        self.grid = BeatGrid(start: grid.start + calibration, bpm: grid.bpm)
        // Three or four keys rarely land as one.
        self.tolerance = tolerance * 1.5
        self.held = held
        marks = Array(repeating: nil, count: chords.count)
    }

    /// The bar being played; nil before the first and after the last.
    public var current: Int? { chords.indices.contains(bar) ? bar : nil }
    public var heldKeys: Set<Int> { held }

    public mutating func handle(_ event: NoteEvent) {
        advance(to: event.timestamp)
        let key = Int(event.midiNote)
        guard event.isNoteOn else { return _ = held.remove(key) }
        held.insert(key)
        guard let current else { return }
        hasPlayed = true
        guard chords[current].contains(key) else { return extras += 1 }
        add([key], at: event.timestamp)
    }

    public mutating func advance(to time: ContinuousClock.Instant) {
        let beat = grid.beat(at: time) + Self.early
        let now = beat < 0 ? -1 : min(chords.count, Int(beat / Double(beatsPerBar)))
        while bar < now {
            if let current { marks[current] = verdict }
            bar += 1
            found = []
            completedOnTheBeat = false
            // Keys held over from the last chord sound in this one too.
            if let current { add(held.filter(chords[current].contains), at: start(of: current)) }
        }
    }

    private func start(of bar: Int) -> ContinuousClock.Instant { grid.time(ofBeat: Double(bar * beatsPerBar)) }

    private mutating func add(_ keys: Set<Int>, at time: ContinuousClock.Instant) {
        guard let current else { return }
        let all = Set(chords[current].pitchClasses), wasFull = found == all
        found.formUnion(keys.map(AnswerJudge.pitchClass))
        if !wasFull, found == all { completedOnTheBeat = time <= start(of: current) + tolerance }
    }

    private var verdict: Mark {
        guard let current else { return .none }
        if found.count == Set(chords[current].pitchClasses).count { return .full(onTheBeat: completedOnTheBeat) }
        return found.isEmpty ? .none : .partly
    }

    /// The marks, with the bar being played as soon as it's full.
    public var shown: [Mark?] {
        var shown = marks
        if let current, verdict.isFull { shown[current] = verdict }
        return shown
    }

    public var fullCount: Int { marks.count { $0?.isFull == true } }
    public var onTheBeatCount: Int { marks.count { $0 == .full(onTheBeat: true) } }
    public var share: Double { Double(fullCount) / Double(chords.count) }
    public var isClean: Bool { fullCount == chords.count && extras == 0 }

    /// "Every chord, 6 of them right on the first beat" or "5 of 8 chords".
    public var summary: String {
        guard fullCount == chords.count else { return "\(fullCount) of \(chords.count) chords last time round" }
        if extras > 0 { return "Every chord last time round, and \(extras == 1 ? "another note" : "a few other notes")" }
        return onTheBeatCount == chords.count ? "Every chord, right on the first beat" : "Every chord, \(onTheBeatCount) of them on the first beat"
    }
}

/// Chord Backing's settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct BackingSettings: Codable, Sendable, Equatable {
    public var level = BackingLevel.all
    public var shape = BackingShape.rootPosition
    /// The chord's keys are lit. Without, they're marked after two misses.
    public var lightsKeys = true
    public var bpm = 76
    public var bandVolume = 0.6
    public var tempoFollows = true

    public static let tempoRange = 50...140

    public init() {}

    public func candidates() -> [BackingItem] {
        Backing.all.filter { level == .all || $0.level == level }.map(BackingItem.init)
    }

    private enum CodingKeys: String, CodingKey { case level, shape, lightsKeys, bpm, bandVolume, tempoFollows }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = BackingSettings()
        level = (try? c.decodeIfPresent(BackingLevel.self, forKey: .level)) ?? d.level
        shape = (try? c.decodeIfPresent(BackingShape.self, forKey: .shape)) ?? d.shape
        lightsKeys = (try? c.decodeIfPresent(Bool.self, forKey: .lightsKeys)) ?? d.lightsKeys
        bpm = ((try? c.decodeIfPresent(Int.self, forKey: .bpm)) ?? d.bpm).clamped(to: Self.tempoRange)
        bandVolume = ((try? c.decodeIfPresent(Double.self, forKey: .bandVolume)) ?? d.bandVolume).clamped(to: 0...1)
        tempoFollows = (try? c.decodeIfPresent(Bool.self, forKey: .tempoFollows)) ?? d.tempoFollows
    }
}
