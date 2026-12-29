import Foundation


/// Something played against a grid of beats, from the count-in to the last note.
public protocol TimedRun: Sendable, Equatable {
    var grid: BeatGrid { get }
    mutating func handle(noteOnAt time: ContinuousClock.Instant, key: Int)
    /// Time has passed: what can't be played any more is missed.
    mutating func advance(to time: ContinuousClock.Instant)
    /// Every note has been played or missed.
    var isSettled: Bool { get }
    /// Something has been played or missed.
    var hasBegun: Bool { get }
    /// When the last bar is over.
    var end: ContinuousClock.Instant { get }
}

extension TimedRun {
    /// Every note is settled and the last bar is over.
    public func isOver(at time: ContinuousClock.Instant) -> Bool { isSettled && time >= end }
}

/// How long something is and when its notes come, for the click and for playing it to the player.
public struct BeatPlan: Sendable, Equatable {
    public var beatsPerBar: Int
    public var beatCount: Int
    /// In beats, ascending.
    public var onsets: [Double]
    /// Beats before the first full bar.
    public var pickupBeats: Int

    public init(beatsPerBar: Int, beatCount: Int, onsets: [Double], pickupBeats: Int = 0) {
        self.beatsPerBar = beatsPerBar
        self.beatCount = beatCount
        self.onsets = onsets
        self.pickupBeats = pickupBeats
    }

    public init(_ pattern: RhythmPattern) {
        self.init(beatsPerBar: pattern.beatsPerBar, beatCount: pattern.beatCount, onsets: pattern.heardOnsets)
    }

    /// Beats counted in before it starts: a bar, or as many bars as make at least three beats. A pickup takes the place of
    /// the count's last beats, so that the accent falls where the bars begin.
    public var countInBeats: Int {
        var beats = beatsPerBar - pickupBeats
        while beats < 3 { beats += beatsPerBar }
        return beats
    }
}

/// One time through a rhythm: the pattern, when its beats fall, and how the playing went.
public struct RhythmRun: TimedRun {
    /// How one figure went, for the stats.
    public struct FigureResult: Sendable, Equatable {
        public let figure: RhythmFigure
        /// Every note on time, and nothing played that isn't written.
        public let isCorrect: Bool
        /// How far off its notes were on average, early or late. Nil when nothing was played (a rest, or all missed).
        public let averageDistance: Duration?
    }

    public let pattern: RhythmPattern
    /// When the player is expected on each beat: the click, moved by their calibration. Beat 0 is the first beat of the
    /// pattern, after the count-in.
    public let grid: BeatGrid
    public private(set) var judge: RhythmJudge

    public init(pattern: RhythmPattern, grid: BeatGrid, tolerance: Duration = RhythmJudge.defaultTolerance,
                calibration: Duration = .zero) {
        self.pattern = pattern
        self.grid = BeatGrid(start: grid.start + calibration, bpm: grid.bpm)
        judge = RhythmJudge(beats: pattern.heardOnsets, grid: self.grid, tolerance: tolerance)
    }

    public var end: ContinuousClock.Instant { grid.time(ofBeat: Double(pattern.beatCount)) }

    /// Any key counts. Tapping along with the count-in is fine, and so is a last tap on the beat after the end.
    public mutating func handle(noteOnAt time: ContinuousClock.Instant, key: Int = 0) {
        guard time >= grid.start - judge.window else { return }
        var next = judge
        if case .extra = next.handle(noteOnAt: time), time >= end - judge.tolerance { return }
        judge = next
    }

    public mutating func advance(to time: ContinuousClock.Instant) { judge.advance(to: time) }

    public var isSettled: Bool { judge.isFinished }
    public var hasBegun: Bool { judge.results.contains { $0 != .pending } }

    public var isClean: Bool { judge.isClean }

    /// Offsets of the notes played, in seconds; negative is early.
    private var offsets: [Double] {
        judge.results.compactMap { if case .hit(let hit) = $0 { hit.offset.seconds } else { nil } }
    }

    /// How far off the beat the notes were on average, early or late. Nil when none were played.
    public var averageDistance: Duration? {
        let offsets = offsets
        return offsets.isEmpty ? nil : .seconds(offsets.reduce(0) { $0 + abs($1) } / Double(offsets.count))
    }

    /// Everything lands about equally far off, on one side: more likely a delay in the equipment than the playing.
    public var suggestsCalibration: Bool {
        let offsets = offsets
        guard offsets.count >= 5 else { return false }
        let mean = offsets.reduce(0, +) / Double(offsets.count)
        let spread = (offsets.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(offsets.count)).squareRoot()
        return abs(mean) >= 0.04 && spread <= 0.03
    }

    public var figureResults: [FigureResult] {
        let extraBeats = judge.extraTimes.map(grid.beat(at:))
        return pattern.placed.enumerated().map { index, place in
            let hits = judge.results[place.notes].compactMap { if case .hit(let hit) = $0 { hit } else { nil } }
            let start = index == 0 ? -.infinity : Double(place.startBeat)
            let end = index == pattern.placed.count - 1 ? .infinity : Double(place.startBeat + place.figure.beats)
            let hasExtra = extraBeats.contains { (start..<end).contains($0) }
            let distance = hits.isEmpty ? nil : hits.reduce(Duration.zero) { $0 + max($1.offset, .zero - $1.offset) } / hits.count
            return FigureResult(figure: place.figure,
                                isCorrect: !hasExtra && hits.count == place.notes.count && hits.allSatisfy { $0.timing == .onTime },
                                averageDistance: distance)
        }
    }

    public struct Summary: Sendable, Equatable {
        public var onTime = 0, early = 0, late = 0, missed = 0, extra = 0
    }

    public var summary: Summary {
        var summary = Summary(extra: judge.extras)
        for result in judge.results {
            switch result {
            case .hit(let hit):
                switch hit.timing {
                case .onTime: summary.onTime += 1
                case .early: summary.early += 1
                case .late: summary.late += 1
                }
            case .missed: summary.missed += 1
            case .pending: break
            }
        }
        return summary
    }
}

extension StatsBook {
    /// Adds a finished run, figure by figure. The time kept per figure is how far off the beat its notes were, so the
    /// selector's "slow" figures are here the sloppy ones.
    /// `mode` is where it goes in the history.
    public mutating func record(_ run: RhythmRun, mode: String = PracticeHistory.modeID(ofKey: RhythmFigure.statsPrefix), at date: Date, sinceLastAnswer: Double? = nil, calendar: Calendar = .current) {
        let beats = run.pattern.countInBeats + run.pattern.beatCount
        history.record(mode: mode, isCorrect: run.isClean,
                       seconds: (run.grid.beatDuration * beats).seconds, sinceLastAnswer: sinceLastAnswer,
                       on: PracticeDay(date, calendar: calendar))
        for result in run.figureResults {
            entries[result.figure.statsKey(run.pattern.feel), default: NoteStats()]
                .record(isCorrect: result.isCorrect, responseTime: result.averageDistance, at: date)
        }
    }
}
