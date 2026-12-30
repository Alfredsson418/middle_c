/// A written rhythm: full bars of figures, with a quarter note as the beat, or a dotted quarter in compound time (6/8).
public struct RhythmPattern: Sendable, Hashable {
    /// A figure where it stands. `notes` are the indices of its notes among all the pattern's notes, rests left out.
    public struct Placed: Sendable, Hashable {
        public let figure: RhythmFigure
        public let bar: Int
        /// From the start of the pattern.
        public let startBeat: Int
        public let notes: Range<Int>
    }

    public let beatsPerBar: Int
    public let bars: [[RhythmFigure]]
    public let placed: [Placed]
    public let feel: RhythmFeel

    /// Nil if a bar isn't exactly full, a figure stands where it doesn't belong, or there are two kinds of beat.
    public init?(beatsPerBar: Int, bars: [[RhythmFigure]], feel: RhythmFeel = .straight) {
        guard !bars.isEmpty, Set(bars.joined().map(\.isCompound)).count == 1 else { return nil }
        var placed: [Placed] = []
        var note = 0
        for (bar, figures) in bars.enumerated() {
            var beat = 0
            for figure in figures {
                guard figure.fits(atBeat: beat, beatsPerBar: beatsPerBar) else { return nil }
                placed.append(Placed(figure: figure, bar: bar, startBeat: bar * beatsPerBar + beat,
                                     notes: note..<note + figure.noteCount))
                note += figure.noteCount
                beat += figure.beats
            }
            guard beat == beatsPerBar else { return nil }
        }
        self.beatsPerBar = beatsPerBar
        self.bars = bars
        self.placed = placed
        self.feel = feel
    }

    public var beatCount: Int { bars.count * beatsPerBar }

    /// Beats are dotted quarters: 6/8, 9/8 or 12/8.
    public var isCompound: Bool { bars[0][0].isCompound }
    public var ticksPerBeat: Int { bars[0][0].ticksPerBeat }
    /// What stands at the start: 3 over 4, or 9 over 8.
    public var timeSignature: (top: Int, bottom: Int) { isCompound ? (beatsPerBar * 3, 8) : (beatsPerBar, 4) }

    /// The beat each note is written on (from 0; 1.5 is the "and" of beat 2).
    public var onsets: [Double] {
        placed.flatMap { place in
            zip(place.figure.symbols, place.figure.offsets).filter { !$0.0.isRest }.map { Double(place.startBeat) + $1 }
        }
    }

    /// The beat each note is heard on: later off the beat, with swing.
    public var heardOnsets: [Double] { onsets.map(feel.heard) }

    /// The count said at a tick of the pattern: "1 e & a 2 …", "1 trip let 2 …" for triplets, starting over in each bar. In compound time
    /// every eighth has its number: "1 2 3 4 5 6".
    public func count(atTick tick: Int) -> String {
        if isCompound {
            let eighth = Score.ticksPerQuarter / 2
            return tick % eighth == 0 ? "\(tick / eighth % (beatsPerBar * 3) + 1)" : "&"
        }
        return switch tick % Score.ticksPerQuarter {
        case 0: "\(tick / Score.ticksPerQuarter % beatsPerBar + 1)"
        case 3: "e"
        case 6: "&"
        case 9: "a"
        case 4: "trip"
        default: "let"
        }
    }

    /// Ticks between the counts that are said through a held note.
    public var ticksPerCount: Int { isCompound ? Score.ticksPerQuarter / 2 : Score.ticksPerQuarter }

    public var countInBeats: Int { BeatPlan(self).countInBeats }
}

/// Makes up rhythms from a level's figures. Each has at least one figure chosen like any other practice item, and the rest
/// lean the same way, so weak ones come up more.
public struct RhythmGenerator: Sendable {
    /// What it can use.
    let choices: [RhythmFigure]
    /// What comes up twice as much: the level's own figures, more than those carried along.
    let fresh: Set<RhythmFigure>
    public let beatsPerBar: Int
    public let barCount: Int
    public let feel: RhythmFeel
    /// 0 to 1: how much more there is of short notes.
    var busyness = 0.0

    public init(level: RhythmLevel, beatsPerBar: Int, barCount: Int, feel: RhythmFeel = .straight) {
        self.init(choices: level.figures, fresh: Set(level.newFigures), beatsPerBar: beatsPerBar, barCount: barCount, feel: feel)
    }

    init(choices: [RhythmFigure], fresh: Set<RhythmFigure>, beatsPerBar: Int, barCount: Int, feel: RhythmFeel = .straight, busyness: Double = 0) {
        self.choices = choices
        self.fresh = fresh
        self.beatsPerBar = beatsPerBar
        self.barCount = barCount
        self.feel = feel
        self.busyness = busyness
    }

    /// The level's figures that have a place in this meter.
    public var figures: [RhythmFigure] {
        choices.filter { figure in (0..<beatsPerBar).contains { figure.fits(atBeat: $0, beatsPerBar: beatsPerBar) } }
    }

    /// A note a beat long.
    private var plain: RhythmFigure { choices.contains(where: \.isCompound) ? .compoundBeat : .quarter }

    /// `focus` is surely in it; without one it's chosen by how each figure goes.
    public func pattern(stats: StatsBook, excluding previous: RhythmPattern?, focus wanted: RhythmFigure? = nil,
                        using rng: inout some RandomNumberGenerator) -> RhythmPattern {
        let choices = figures.map { FigureItem(figure: $0, feel: feel) }
        let selector = WeightedSelector()
        let focus = wanted ?? selector.select(from: choices, stats: stats, excluding: nil, using: &rng)?.figure ?? plain
        let shares = shares(stats: stats)
        var fallback: RhythmPattern?
        for _ in 0..<200 {
            let bars = (0..<barCount).map { _ in bar(shares: shares, using: &rng) }
            guard let pattern = RhythmPattern(beatsPerBar: beatsPerBar, bars: bars, feel: feel), isPlayable(pattern) else { continue }
            if pattern != previous, pattern.placed.contains(where: { $0.figure == focus }) { return pattern }
            if fallback == nil || fallback == previous { fallback = pattern }
        }
        // A note on every beat always works; in practice a pattern is found within a few tries.
        return fallback ?? RhythmPattern(beatsPerBar: beatsPerBar,
                                         bars: Array(repeating: Array(repeating: plain, count: beatsPerBar), count: barCount), feel: feel)!
    }

    /// How often each figure comes up: weak ones more.
    private func shares(stats: StatsBook) -> [(figure: RhythmFigure, share: Double)] {
        let choices = figures.map { FigureItem(figure: $0, feel: feel) }
        let weights = WeightedSelector().weights(for: choices, stats: stats, excluding: nil)
        return zip(choices, weights).map { ($0.figure, share(of: $0.figure) * $1) }
    }

    private func bar(shares: [(figure: RhythmFigure, share: Double)], using rng: inout some RandomNumberGenerator) -> [RhythmFigure] {
        var figures: [RhythmFigure] = []
        var beat = 0
        while beat < beatsPerBar {
            let options = shares.filter { $0.figure.fits(atBeat: beat, beatsPerBar: beatsPerBar) }
            var pick = Double.random(in: 0..<options.reduce(0) { $0 + $1.share }, using: &rng)
            let figure = options.first { pick -= $0.share; return pick < 0 }?.figure ?? plain
            figures.append(figure)
            beat += figure.beats
        }
        return figures
    }

    /// Long notes and rests are kept sparse, and the level's own figures come up more than the ones carried along.
    private func share(of figure: RhythmFigure) -> Double {
        let base = switch figure {
        case .whole, .dottedHalf: 0.3
        case .quarterRest, .half, .compoundHold, .compoundRest: 0.6
        default: 1.0
        }
        return (fresh.contains(figure) ? base * 2 : base) * (figure.noteCount > figure.beats ? 1 + 2 * busyness : 1)
    }

    /// Starts with a note (so the count-in leads somewhere), has more to it than a long note per bar, and never leaves
    /// two beats in a row silent.
    private func isPlayable(_ pattern: RhythmPattern) -> Bool {
        let figures = pattern.placed.map(\.figure)
        return pattern.onsets.first == 0 && pattern.onsets.count > pattern.bars.count
            && !zip(figures, figures.dropFirst()).contains { $0.noteCount == 0 && $1.noteCount == 0 }
            && Set(figures).count > 1
            // With swing on there's something to swing.
            && (!feel.isSwung || figures.contains(where: \.hasOffbeat))
    }
}

extension RhythmGenerator {
    /// A rhythm for a melody of `noteCount` notes: one or two bars in 4/4 or 3/4, ending on a note of at least a beat, so
    /// the melody comes to rest. Figures that go badly in Rhythm Reading come up more.
    /// `beatsPerBar` and `barCount` fix those; the number of notes has to fit.
    static func melodyRhythm(level: RhythmLevel, noteCount: Int, beatsPerBar: Int? = nil, barCount: Int? = nil, stats: StatsBook,
                             using rng: inout some RandomNumberGenerator) -> RhythmPattern {
        let meters = beatsPerBar.map { [$0] } ?? [4, 4, 3]
        let generators = meters.map { beats in
            // About as many bars as the notes fill at a beat each.
            let bars = (noteCount + beats - 1) / beats
            return (barCount.map { $0...$0 } ?? max(1, bars - 1)...bars + 1).map { RhythmGenerator(level: level, beatsPerBar: beats, barCount: $0) }
        }
        let shares = generators.map { $0[0].shares(stats: stats) }
        for _ in 0..<500 {
            let meter = generators.indices.randomElement(using: &rng)!
            let generator = generators[meter].randomElement(using: &rng)!
            let bars = (0..<generator.barCount).map { _ in generator.bar(shares: shares[meter], using: &rng) }
            guard bars.reduce(0, { $0 + $1.reduce(0) { $0 + $1.noteCount } }) == noteCount,
                  let last = bars.last?.last, last.noteCount == 1, last.symbols.count == 1,
                  let pattern = RhythmPattern(beatsPerBar: generator.beatsPerBar, bars: bars), generator.isPlayable(pattern) else { continue }
            return pattern
        }
        return .steady(noteCount: noteCount)
    }
}

/// A figure as something to choose between.
private struct FigureItem: QuizItem {
    let figure: RhythmFigure
    let feel: RhythmFeel
    /// Unused: rhythm has no pitch.
    var pitch: SpelledPitch { SpelledPitch(.c, octave: 4) }
    var statsKey: String { figure.statsKey(feel) }
}
