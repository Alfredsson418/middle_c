import Foundation

/// Two ways of dividing the same time, one in each hand.
public enum CrossRhythm: String, CaseIterable, Codable, Sendable {
    /// Over two beats, with room between the notes.
    case wideThreeRight, wideThreeLeft
    /// Within a beat.
    case threeRight, threeLeft
    case fourRight, fourLeft

    public var title: String {
        switch self {
        case .wideThreeRight, .threeRight: "Three Against Two"
        case .wideThreeLeft, .threeLeft: "Two Against Three"
        case .fourRight: "Four Against Three"
        case .fourLeft: "Three Against Four"
        }
    }

    /// "Three in the right hand, two in the left, over two beats".
    public var detail: String {
        let numbers = [2: "two", 3: "three", 4: "four"]
        let text = "\(numbers[parts.right]!.capitalized) in the right hand, \(numbers[parts.left]!) in the left"
        return text + (isWide ? ", over two beats" : ", in every beat")
    }

    /// Short, for lists: "3 : 2 over two beats".
    public var label: String { "\(parts.right) : \(parts.left) \(isWide ? "over two beats" : "in a beat")" }

    /// What's heard when both are right: which hand plays at each point, in order.
    public var order: String {
        switch self {
        case .wideThreeRight, .threeRight: "Together – right – left – right"
        case .wideThreeLeft, .threeLeft: "Together – left – right – left"
        case .fourRight: "Together – right – left – right – left – right"
        case .fourLeft: "Together – left – right – left – right – left"
        }
    }

    public var isWide: Bool { self == .wideThreeRight || self == .wideThreeLeft }

    /// Notes in each hand, right over left.
    public var parts: (right: Int, left: Int) {
        switch self {
        case .wideThreeRight, .threeRight: (3, 2)
        case .wideThreeLeft, .threeLeft: (2, 3)
        case .fourRight: (4, 3)
        case .fourLeft: (3, 4)
        }
    }

    /// Two bars of it, each coming to rest on its last beats.
    public func pattern(_ hand: Hand) -> RhythmPattern {
        let count = hand == .right ? parts.right : parts.left
        let bars: [[RhythmFigure]]
        if isWide {
            let figure: [RhythmFigure] = count == 3 ? [.quarterTriplet] : [.quarter, .quarter]
            bars = [figure + figure, figure + [.half]]
        } else {
            let figure: RhythmFigure = switch count {
            case 2: .eighths
            case 3: .eighthTriplet
            default: .sixteenths
            }
            bars = Array(repeating: [figure, figure, figure, .quarter], count: 2)
        }
        return RhythmPattern(beatsPerBar: 4, bars: bars)!
    }

    /// The shortest time between a note of one hand and the next of the other, in beats.
    public var gap: Double { (isWide ? 2 : 1) / Double(parts.right * parts.left) }

    public enum Hand: Sendable, CaseIterable { case right, left }
}

/// A cross rhythm as something to practise. Stats are per rhythm (`crossRhythm:threeRight`).
public struct CrossRhythmItem: QuizItem {
    public static let mode = "crossRhythm"
    /// One key for each hand. Any key on its side of the split does as well.
    public static let rightKey = 67, leftKey = 60
    static let split = 64

    public var rhythm: CrossRhythm

    public init(_ rhythm: CrossRhythm) { self.rhythm = rhythm }

    public var statsKey: String { "\(Self.mode):\(rhythm.rawValue)" }
    public var pitch: SpelledPitch { SpelledPitch(midi: Self.leftKey) }

    /// On two staves: the right hand's events first at each moment.
    public var score: Score {
        func text(_ hand: CrossRhythm.Hand) -> String {
            let name = hand == .right ? "G4" : "C4"
            return rhythm.pattern(hand).bars.map { bar in
                bar.flatMap { figure -> [String] in
                    switch figure {
                    case .quarterTriplet: Array(repeating: "\(name)t", count: 3)
                    case .eighthTriplet: Array(repeating: "\(name)'t", count: 3)
                    case .eighths: Array(repeating: "\(name)'", count: 2)
                    case .sixteenths: Array(repeating: "\(name)''", count: 4)
                    case .half: ["\(name)-"]
                    default: [name]
                    }
                }.joined(separator: " ")
            }.joined(separator: " | ")
        }
        return ScoreIllustration(right: text(.right), left: text(.left)).score
    }

    /// Both hands' notes in order, for the click and for Listen.
    public var plan: BeatPlan {
        BeatPlan(beatsPerBar: 4, beatCount: 8, onsets: moments.map(\.beat))
    }

    public var moments: [(beat: Double, keys: [Int])] {
        let right = rhythm.pattern(.right).onsets, left = rhythm.pattern(.left).onsets
        // Thirds of a beat aren't exact, so the same moment is found by being near enough.
        var moments = right.map { (beat: $0, keys: [Self.rightKey]) }
        for beat in left {
            if let same = moments.firstIndex(where: { abs($0.beat - beat) < 0.01 }) { moments[same].keys.append(Self.leftKey) } else { moments.append((beat, [Self.leftKey])) }
        }
        return moments.sorted { $0.beat < $1.beat }
    }
}

/// One time through: each hand judged by itself, so a note of one is never taken for one of the other.
public struct CrossRun: TimedRun {
    public let rhythm: CrossRhythm
    public private(set) var right: RhythmRun
    public private(set) var left: RhythmRun

    public init(_ rhythm: CrossRhythm, grid: BeatGrid, tolerance: Duration = RhythmJudge.defaultTolerance, calibration: Duration = .zero) {
        self.rhythm = rhythm
        // Close enough to the other hand's note isn't on time any more, however slack the setting.
        let tolerance = min(tolerance, .seconds(grid.beatDuration.seconds * rhythm.gap * 0.4))
        right = RhythmRun(pattern: rhythm.pattern(.right), grid: grid, tolerance: tolerance, calibration: calibration)
        left = RhythmRun(pattern: rhythm.pattern(.left), grid: grid, tolerance: tolerance, calibration: calibration)
    }

    public subscript(hand: CrossRhythm.Hand) -> RhythmRun { hand == .right ? right : left }

    public var grid: BeatGrid { right.grid }
    public var end: ContinuousClock.Instant { right.end }
    public var isSettled: Bool { right.isSettled && left.isSettled }
    public var hasBegun: Bool { right.hasBegun || left.hasBegun }

    public mutating func handle(noteOnAt time: ContinuousClock.Instant, key: Int) {
        if key >= CrossRhythmItem.split { right.handle(noteOnAt: time, key: key) } else { left.handle(noteOnAt: time, key: key) }
    }

    public mutating func advance(to time: ContinuousClock.Instant) {
        right.advance(to: time)
        left.advance(to: time)
    }

    public var isClean: Bool { right.isClean && left.isClean }

    /// How far off the notes were on average, in either hand; nil when nothing was played.
    public var averageDistance: Duration? {
        let distances = [right, left].flatMap(\.judge.results).compactMap { if case .hit(let hit) = $0 { max(hit.offset, .zero - hit.offset) } else { nil } }
        return distances.isEmpty ? nil : distances.reduce(.zero, +) / distances.count
    }

    /// One per written note of each hand, for the staff.
    public func marks(_ hand: CrossRhythm.Hand) -> [TempoResult.Mark?] {
        self[hand].judge.results.map {
            switch $0 {
            case .pending: nil
            case .missed: .missed
            case .hit(let hit):
                switch hit.timing {
                case .onTime: .right
                case .early: .early
                case .late: .late
                }
            }
        }
    }

    /// A hand's note belongs between two of the other's, but was played together with one of them.
    var gaveIn: CrossRhythm.Hand? {
        // The one with fewer notes is the one that's pulled along.
        let hand: CrossRhythm.Hand = rhythm.parts.right < rhythm.parts.left ? .right : .left
        let run = self[hand], due = run.pattern.onsets, other = rhythm.pattern(hand == .right ? .left : .right).onsets
        let between = due.indices.filter { index in !other.contains { abs($0 - due[index]) < 0.01 } }
        // That far off, it often counts as an extra note and a missed one.
        let extras = run.judge.extraTimes.map(grid.beat(at:))
        let pulled = between.filter { index in
            let played: [Double] = if case .hit(let hit) = run.judge.results[index] { [due[index] + hit.offset.seconds / grid.beatDuration.seconds] } else { extras }
            return played.contains { played in
                (0.6...1.4).contains(abs(played - due[index]) / rhythm.gap) && other.contains { abs($0 - played) < rhythm.gap * 0.4 }
            }
        }
        return pulled.count * 2 >= between.count ? hand : nil
    }

    /// How it went, in words.
    public var text: String {
        guard hasBegun, averageDistance != nil else { return "Nothing was played" }
        if isClean { return "Both hands even, right through" }
        if left.averageDistance == nil { return "Only the right hand was heard. The left plays below E, the right from E up." }
        if right.averageDistance == nil { return "Only the left hand was heard. The right plays from E up, the left below it." }
        if let hand = gaveIn {
            return "The \(hand == .left ? "left" : "right") hand gave in and went along with the other. Its notes fall **between**: \(rhythm.order.lowercased())."
        }
        if right.isClean { return "The right hand was even. Listen to the left one next time." }
        if left.isClean { return "The left hand was even. Listen to the right one next time." }
        let missed = right.summary.missed + left.summary.missed
        return missed > 2 ? "A few notes went missing. Slower is fine: the pattern matters, not the speed." : "Close. Say the order while you play: \(rhythm.order.lowercased())."
    }
}

extension StatsBook {
    /// The time kept is how far off the beat the notes were, as for rhythms.
    public mutating func record(_ run: CrossRun, at date: Date, sinceLastAnswer: Double? = nil, calendar: Calendar = .current) {
        let item = CrossRhythmItem(run.rhythm), beats = item.plan.countInBeats + item.plan.beatCount
        history.record(mode: CrossRhythmItem.mode, isCorrect: run.isClean, seconds: (run.grid.beatDuration * beats).seconds,
                       sinceLastAnswer: sinceLastAnswer, on: PracticeDay(date, calendar: calendar))
        entries[item.statsKey, default: NoteStats()].record(isCorrect: run.isClean, responseTime: run.averageDistance, at: date)
    }
}

/// The settings of Two Against Three. Hand-written decoding with defaults, like `PracticeSettings`.
public struct CrossRhythmSettings: Codable, Sendable, Equatable {
    /// Four against three is for later.
    public var rhythms: Set<CrossRhythm> = [.wideThreeRight, .wideThreeLeft, .threeRight, .threeLeft]
    public var bpm = 50

    public init() {}

    /// Every one if none are picked.
    public func candidates() -> [CrossRhythmItem] { CrossRhythm.allCases.filter { rhythms.isEmpty || rhythms.contains($0) }.map(CrossRhythmItem.init) }

    public func next(stats: StatsBook, excluding previous: CrossRhythmItem?, using rng: inout some RandomNumberGenerator) -> CrossRhythmItem? {
        // The first ever has room between its notes.
        if previous == nil, candidates().allSatisfy({ stats[$0] == nil }) { return candidates().first }
        return WeightedSelector().select(from: candidates(), stats: stats, excluding: previous, using: &rng)
    }

    private enum CodingKeys: String, CodingKey { case rhythms, bpm }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = CrossRhythmSettings()
        rhythms = (try? c.decodeIfPresent([String].self, forKey: .rhythms))?.map { Set($0.compactMap(CrossRhythm.init(rawValue:))) } ?? d.rhythms
        bpm = ((try? c.decodeIfPresent(Int.self, forKey: .bpm)) ?? d.bpm).clamped(to: MetronomeSettings.tempoRange)
    }
}

extension Score {
    /// Bars where something falls between the notes of a triplet, as in two against three.
    public var crossedBars: [Int] {
        var bars: Set<Int> = []
        for group in tripletGroups {
            guard let first = group.first, let last = group.last else { continue }
            let start = events[first].start, end = events[last].start + events[last].symbol.ticks, step = group.map { events[$0].symbol.ticks }.min()!
            if events.contains(where: { (start..<end).contains($0.start) && !($0.start - start).isMultiple(of: step) }) { bars.insert(bar(of: events[first])) }
        }
        return bars.sorted()
    }
}
