/// Everything that decides how hard a rhythm is.
public struct RhythmDemand: Sendable, Equatable {
    public var figures: [RhythmFigure] = [.quarter, .half]
    public var meters = [4]
    public var bars = 2
    public var bpm = 60
    public var canSwing = false
    /// 0 to 1: how much there is of short notes.
    public var busyness = 0.0
}

public enum RhythmChange: EndlessChange {
    case figures([RhythmFigure]), meter(Int), bars(Int), faster(Int), swing, busier

    public func apply(to demand: inout RhythmDemand) {
        switch self {
        case .figures(let figures): demand.figures += figures
        case .meter(let beats): demand.meters.append(beats)
        case .bars(let bars): demand.bars = bars
        case .faster(let bpm): demand.bpm = min(demand.bpm + bpm, MetronomeSettings.tempoRange.upperBound)
        case .swing: demand.canSwing = true
        case .busier: demand.busyness = min(1, demand.busyness + 0.1)
        }
    }

    public var title: String {
        switch self {
        case .figures(let figures): figures.count == 1 ? figures[0].title : "Long notes"
        case .meter(let beats): beats == 3 ? "Three beats in a bar" : "Two beats in a bar"
        case .bars(let bars): "\(bars) bars"
        case .faster: "A little faster"
        case .swing: "Swing"
        case .busier: "Busier rhythms"
        }
    }

    public var tip: String {
        switch self {
        case .figures(let figures): Self.tip(figures[0])
        case .meter(let beats): beats == 3 ? "Count one, two, three. The first beat is the strong one, and it comes round sooner than you may expect."
            : "Count one, two, as in a march. Every other beat is a strong one."
        case .bars: "The same things, for longer. If you fall out, listen for the click, find beat 1 and get back in there."
        case .faster: "The tempo goes up by a few beats a minute. You can change it yourself, and the next steps go on from yours."
        case .swing: "When it says Swing above the music, pairs of eighths are long and short: count 1 and-a 2, and play the short note late."
        case .busier: "More short notes in every bar. Look for groups you know instead of reading note by note."
        }
    }

    private static func tip(_ figure: RhythmFigure) -> String {
        switch figure {
        case .quarter, .half: "A quarter note lasts a beat, a half note two."
        case .dottedHalf, .whole: "A dot adds half: a dotted half note lasts three beats. A whole note lasts four. Keep counting while they sound."
        case .quarterRest: "A beat of silence. Count it as you would a note, and don’t play."
        case .eighths: "Two notes joined by a beam share a beat: count 1 & 2 &."
        case .offbeatEighth: "A short rest on the beat, and the note on the & after it. Feel the click, and answer it."
        case .dottedQuarterEighth: "The long note lasts a beat and a half, and the short one comes on the & of the next beat: 1 (2) &."
        case .eighthQuarterEighth: "Short, long, short: 1 & (2) &. Nothing is played on the second beat, though it’s counted."
        case .sixteenths: "Two beams: four even notes to a beat, 1 e & a."
        case .eighthTwoSixteenths: "One longer and two quick: 1 & a."
        case .twoSixteenthsEighth: "Two quick and one longer: 1 e &."
        case .dottedEighthSixteenth: "Long and very short: 1 … a. The short one leans on the beat that follows."
        case .sixteenthEighthSixteenth: "Quick, longer, quick: 1 e … a. Nothing falls on the &."
        case .eighthTriplet: "Three notes with a small 3 share one beat evenly: say 1-trip-let."
        case .quarterEighthTriplet: "Long and short, two parts and one: 1 … let."
        case .quarterTriplet: "Three even notes over two beats."
        case .compoundBeat, .compoundHold, .compoundRest, .compoundEighths, .compoundLongShort, .compoundDotted: "Each beat has three eighths."
        }
    }

    public var lesson: String? {
        switch self {
        case .figures(let figures):
            switch figures[0] {
            case .quarter, .half, .dottedHalf, .whole, .quarterRest: "rhythm.beats"
            case .eighths: "rhythm.eighths"
            case .offbeatEighth, .dottedQuarterEighth, .eighthQuarterEighth: "rhythm.offBeats"
            case .eighthTriplet: nil
            default: "rhythm.sixteenths"
            }
        case .meter: "rhythm.bars"
        case .swing: "rhythm.swing"
        case .bars, .faster, .busier: nil
        }
    }

    public var kind: Int {
        switch self {
        case .figures(let figures): 100 + RhythmFigure.allCases.firstIndex(of: figures[0])!
        case .meter(let beats): 10 + beats
        case .bars: 0
        case .faster: 1
        case .swing: 2
        case .busier: 3
        }
    }
}

public struct RhythmStep: Sendable, Equatable {
    public let number: Int
    public let demand: RhythmDemand
    public let change: RhythmChange?

    public init(_ number: Int) {
        let step = Self.plan.step(number)
        self.number = max(1, number)
        demand = step.demand
        change = step.change
    }

    static var plan: EndlessPlan<RhythmChange> {
        EndlessPlan(start: RhythmDemand(), new: [
            .figures([.quarterRest]), .figures([.eighths]), .figures([.dottedHalf, .whole]), .meter(3), .bars(4), .figures([.offbeatEighth]), .faster(8),
            .figures([.dottedQuarterEighth]), .figures([.eighthQuarterEighth]), .figures([.sixteenths]), .meter(2), .figures([.eighthTwoSixteenths]),
            .figures([.twoSixteenthsEighth]), .faster(8), .swing, .figures([.eighthTriplet]), .figures([.dottedEighthSixteenth]), .busier,
            .figures([.sixteenthEighthSixteenth]), .bars(6), .faster(8), .busier, .bars(8),
        ]) { index, demand in [.faster(4), .busier, .bars(demand.bars + 2)][index % 3] }
    }

    public static func news(after: Int, through: Int) -> [RhythmChange] { plan.news(after: after, through: through) }
}

/// A rhythm made up for a step.
public struct RhythmPiece: Sendable, Equatable {
    public let step: Int
    public let pattern: RhythmPattern
    public let news: [EndlessNews]
}

extension PracticeSettings {
    public func nextRhythm(stats: StatsBook, excluding previous: RhythmPiece?, using rng: inout some RandomNumberGenerator) -> RhythmPiece {
        let level = stats.level(.rhythm), step = RhythmStep(level.step), demand = step.demand
        let news = RhythmStep.news(after: level.introduced, through: level.step)
        // What's new is surely in it at first, and then often.
        let focus = news.last ?? (Int.random(in: 0..<10, using: &rng) < 6 ? step.change : nil)
        let swung = RhythmLevel.offbeats.figures
        let feel: RhythmFeel = focus == .swing || (demand.canSwing && !isShort(focus) && Int.random(in: 0..<4, using: &rng) == 0) ? .swing : .straight
        // Swung eighths, and nothing shorter with them.
        let figures = feel.isSwung ? demand.figures.filter(swung.contains) : demand.figures
        var wanted: RhythmFigure?
        var fresh: Set<RhythmFigure> = []
        if case .figures(let new) = focus {
            wanted = new.randomElement(using: &rng)
            fresh = Set(new)
        }
        var meters = demand.meters.filter { beats in wanted.map { figure in (0..<beats).contains { figure.fits(atBeat: $0, beatsPerBar: beats) } } ?? true }
        if case .meter(let beats) = focus { meters = [beats] }
        let beatsPerBar = meters.randomElement(using: &rng)!

        // A line at a time, so that a long one is as well made as a short one.
        var bars: [[RhythmFigure]] = []
        repeat {
            bars = []
            while bars.count < demand.bars {
                let generator = RhythmGenerator(choices: figures, fresh: fresh, beatsPerBar: beatsPerBar, barCount: min(2, demand.bars - bars.count), feel: feel,
                                                busyness: demand.busyness)
                bars += generator.pattern(stats: stats, excluding: nil, focus: bars.isEmpty ? wanted : nil, using: &rng).bars
            }
        } while bars == previous?.pattern.bars
        return RhythmPiece(step: step.number, pattern: RhythmPattern(beatsPerBar: beatsPerBar, bars: bars, feel: feel)!, news: news.map(EndlessNews.init))
    }

    private func isShort(_ change: RhythmChange?) -> Bool {
        if case .figures(let figures) = change { !RhythmLevel.offbeats.figures.contains(figures[0]) } else { false }
    }
}

extension RhythmRun {
    /// How much of it was on time, 0…1. A note off the beat counts for half, and each extra one takes one away.
    public var share: Double {
        let summary = summary, count = Double(judge.results.count)
        return max(0, Double(summary.onTime) + Double(summary.early + summary.late) / 2 - Double(summary.extra)) / max(1, count)
    }
}
