import Foundation
import Testing
@testable import MiddleCCore

private let start = ContinuousClock.now

@Suite("Rhythm figures and patterns")
struct RhythmPatternTests {
    @Test("Every figure fills whole beats, belongs to one level, and has a place in 4/4", arguments: RhythmFigure.allCases)
    func figures(figure: RhythmFigure) {
        #expect(figure.symbols.reduce(0) { $0 + $1.ticks } == figure.beats * figure.ticksPerBeat)
        #expect(RhythmLevel.allCases.count { $0.newFigures.contains(figure) } == 1)
        #expect((0..<4).contains { figure.fits(atBeat: $0, beatsPerBar: 4) })
    }

    @Test("Onsets count beats, leaving rests out")
    func onsets() throws {
        let pattern = try #require(RhythmPattern(beatsPerBar: 4, bars: [
            [.dottedQuarterEighth, .quarterRest, .offbeatEighth], [.dottedEighthSixteenth, .quarter, .half],
        ]))
        #expect(pattern.onsets == [0, 1.5, 3.5, 4, 4.75, 5, 6])
        #expect(pattern.placed.map(\.notes) == [0..<2, 2..<2, 2..<3, 3..<5, 5..<6, 6..<7])
        #expect(pattern.placed.map(\.startBeat) == [0, 2, 3, 4, 5, 6])
    }

    @Test("Bars must be exactly full, and two-beat figures may not hide the middle of a 4/4 bar")
    func invalid() {
        #expect(RhythmPattern(beatsPerBar: 4, bars: [[.half, .quarter]]) == nil)
        #expect(RhythmPattern(beatsPerBar: 3, bars: [[.half, .half]]) == nil)
        #expect(RhythmPattern(beatsPerBar: 4, bars: [[.quarter, .half, .quarter]]) == nil)
        #expect(RhythmPattern(beatsPerBar: 3, bars: [[.quarter, .half]]) != nil)
        #expect(RhythmPattern(beatsPerBar: 4, bars: []) == nil)
    }

    @Test("In 6/8 a beat is a dotted quarter, and every eighth has its number")
    func compound() throws {
        let pattern = try #require(RhythmPattern(beatsPerBar: 2, bars: [[.compoundLongShort, .compoundDotted], [.compoundHold]]))
        #expect(pattern.timeSignature == (6, 8) && pattern.beatCount == 4 && pattern.countInBeats == 4)
        #expect(zip(pattern.onsets, [0, 2.0 / 3, 1, 1.5, 5.0 / 3, 2]).allSatisfy { abs($0 - $1) < 1e-9 } && pattern.onsets.count == 6)
        #expect(stride(from: 0, to: 42, by: 6).map(pattern.count(atTick:)) == ["1", "2", "3", "4", "5", "6", "1"])
        #expect(RhythmPattern(beatsPerBar: 2, bars: [[.compoundBeat, .quarter]]) == nil)
        #expect(RhythmLevel.compound.meter(beats: 3) == "9/8" && RhythmLevel.triplets.meter(beats: 3) == "3/4")
    }

    @Test("Triplets are counted trip and let, also over two beats")
    func triplets() throws {
        let pattern = try #require(RhythmPattern(beatsPerBar: 4, bars: [[.eighthTriplet, .quarterEighthTriplet, .quarterTriplet]]))
        #expect(pattern.onsets.map { pattern.count(atTick: Int(($0 * 12).rounded())) } == ["1", "trip", "let", "2", "let", "3", "let", "trip"])
    }

    @Test("Beams: one for the group, a second for sixteenths, stubs pointing into the group")
    func beams() {
        func second(_ figure: RhythmFigure) -> [RhythmBeam] { figure.beams.filter { $0.level == 2 } }
        #expect(RhythmFigure.eighths.beams == [RhythmBeam(level: 1, first: 0, last: 1, stubPointsRight: nil)])
        #expect(RhythmFigure.compoundEighths.beams == [RhythmBeam(level: 1, first: 0, last: 2, stubPointsRight: nil)])
        #expect(second(.compoundDotted) == [RhythmBeam(level: 2, first: 1, last: 1, stubPointsRight: false)])
        #expect(second(.sixteenths) == [RhythmBeam(level: 2, first: 0, last: 3, stubPointsRight: nil)])
        #expect(second(.eighthTwoSixteenths) == [RhythmBeam(level: 2, first: 1, last: 2, stubPointsRight: nil)])
        #expect(second(.dottedEighthSixteenth) == [RhythmBeam(level: 2, first: 1, last: 1, stubPointsRight: false)])
        #expect(second(.sixteenthEighthSixteenth) == [RhythmBeam(level: 2, first: 0, last: 0, stubPointsRight: true),
                                                      RhythmBeam(level: 2, first: 2, last: 2, stubPointsRight: false)])
        for figure in [RhythmFigure.quarter, .offbeatEighth, .dottedQuarterEighth, .eighthQuarterEighth, .quarterEighthTriplet, .quarterTriplet, .compoundLongShort] {
            #expect(figure.beams.isEmpty)
        }
    }
}

@Suite("Rhythm generator")
struct RhythmGeneratorTests {
    @Test("Every level and meter gives valid rhythms that start on the beat and use every figure it can")
    func valid() {
        var rng = SeededRandomNumberGenerator(seed: 5)
        for level in RhythmLevel.allCases {
            for beats in RhythmSettings.beatsPerBarChoices {
                for bars in RhythmSettings.barChoices {
                    let generator = RhythmGenerator(level: level, beatsPerBar: beats, barCount: bars)
                    var settings = RhythmSettings()
                    (settings.level, settings.beatsPerBar, settings.bars) = (level, beats, bars)
                    var seen: Set<RhythmFigure> = []
                    var previous: RhythmPattern?
                    for _ in 0..<200 {
                        let pattern = generator.pattern(stats: StatsBook(), excluding: previous, using: &rng)
                        #expect(settings.allows(pattern))
                        #expect(pattern.onsets.first == 0)
                        #expect(pattern.onsets.count > bars)
                        #expect(pattern != previous)
                        seen.formUnion(pattern.placed.map(\.figure))
                        previous = pattern
                    }
                    #expect(seen == Set(generator.figures))
                }
            }
        }
    }

    @Test("A figure that goes badly comes up more")
    func adaptive() {
        func share(_ stats: StatsBook) -> Int {
            var rng = SeededRandomNumberGenerator(seed: 9)
            let generator = RhythmGenerator(level: .sixteenths, beatsPerBar: 4, barCount: 2)
            return (0..<400).count { _ in
                generator.pattern(stats: stats, excluding: nil, using: &rng).placed.contains { $0.figure == .dottedEighthSixteenth }
            }
        }
        var book = StatsBook()
        for figure in RhythmFigure.allCases {
            var stats = NoteStats()
            stats.attempts = 30
            stats.correct = figure == .dottedEighthSixteenth ? 0 : 30
            book.entries[figure.statsKey] = stats
        }
        #expect(share(book) > share(StatsBook()) + 40)
    }
}

@Suite("Rhythm run")
struct RhythmRunTests {
    /// Quarter, two eighths, quarter rest, quarter; at 60 BPM a beat is a second.
    let pattern = RhythmPattern(beatsPerBar: 4, bars: [[.quarter, .eighths, .quarterRest, .quarter]])!

    private func run(tapsAt beats: [Double]) -> RhythmRun {
        var run = RhythmRun(pattern: pattern, grid: BeatGrid(start: start, bpm: 60))
        for beat in beats { run.handle(noteOnAt: start + .seconds(beat)) }
        run.advance(to: start + .seconds(5))
        return run
    }

    @Test("Clean: on time, with taps along the count-in and one on the beat after the end ignored")
    func clean() {
        let run = run(tapsAt: [-3, -2, -1, 0.02, 1, 1.47, 3, 4])
        #expect(run.isClean)
        #expect(run.summary == RhythmRun.Summary(onTime: 4))
        #expect(run.figureResults.map(\.isCorrect) == [true, true, true, true])
        #expect(run.figureResults[2].averageDistance == nil)
    }

    @Test("Early, late, missed and extra notes count against the figure they fall in")
    func mistakes() {
        let run = run(tapsAt: [-0.1, 1, 2.4, 3.15])
        #expect(!run.isClean)
        #expect(run.summary == RhythmRun.Summary(onTime: 1, early: 1, late: 1, missed: 1, extra: 1))
        #expect(run.figureResults.map(\.isCorrect) == [false, false, false, false])
    }

    @Test("Calibration moves what's expected; strictness decides what's on time")
    func calibrationAndStrictness() {
        func run(_ tolerance: Duration, _ calibration: Duration) -> RhythmRun {
            var run = RhythmRun(pattern: pattern, grid: BeatGrid(start: start, bpm: 60), tolerance: tolerance, calibration: calibration)
            for beat in [0, 1, 1.5, 3] { run.handle(noteOnAt: start + .seconds(beat + 0.08)) }
            run.advance(to: start + .seconds(5))
            return run
        }
        #expect(run(.milliseconds(60), .zero).summary.late == 4)
        #expect(run(.milliseconds(90), .zero).isClean)
        #expect(run(.milliseconds(35), .milliseconds(80)).isClean)
    }

    @Test("Suggests calibrating when everything is equally late, not when it's uneven")
    func suggestsCalibration() {
        let five = RhythmPattern(beatsPerBar: 4, bars: [[.quarter, .eighths, .quarter, .quarter]])!
        func run(_ offsets: [Double]) -> RhythmRun {
            var run = RhythmRun(pattern: five, grid: BeatGrid(start: start, bpm: 60))
            for (beat, offset) in zip(five.onsets, offsets) { run.handle(noteOnAt: start + .seconds(beat + offset)) }
            return run
        }
        #expect(run([0.1, 0.12, 0.09, 0.11, 0.1]).suggestsCalibration)
        #expect(!run([0.15, 0, 0.14, -0.02, 0.1]).suggestsCalibration)
        #expect(!run([0.01, 0.02, 0, 0.01, 0]).suggestsCalibration)
    }

    @Test("Over when the last bar is, and not before the last note is settled")
    func over() {
        var run = RhythmRun(pattern: pattern, grid: BeatGrid(start: start, bpm: 60))
        for beat in [0, 1, 1.5, 3] { run.handle(noteOnAt: start + .seconds(beat)) }
        #expect(!run.isOver(at: start + .seconds(3.9)))
        #expect(run.isOver(at: start + .seconds(4)))
    }

    @Test("Stats are kept per figure; a rest adds no time")
    func stats() throws {
        var book = StatsBook()
        book.record(run(tapsAt: [0.04, 1, 1.5, 3.1]), at: .now)
        // Two quarters: one on time, one late.
        let quarter = try #require(book.entries["rhythm:quarter"])
        #expect(quarter.attempts == 2 && quarter.correct == 1)
        #expect(abs((quarter.averageResponseTime ?? 0) - 0.04) < 1e-6)
        let rest = try #require(book.entries["rhythm:quarterRest"])
        #expect(rest.correct == 1 && rest.averageResponseTime == nil)
    }
}

@Suite("Rhythm settings")
struct RhythmSettingsTests {
    @Test("Missing and impossible values fall back")
    func decoding() throws {
        let settings = try JSONDecoder().decode(PracticeSettings.self, from: Data(
            #"{"rhythm":{"level":"polka","beatsPerBar":9,"bars":4,"bpm":900,"strictness":"x","calibrations":{"a":120,"b":9000}}}"#.utf8)).rhythm
        #expect(settings.level == .quarters && settings.beatsPerBar == 4 && settings.bars == 4 && settings.bpm == 208)
        #expect(settings.strictness == .normal)
        #expect(settings.calibration(forOutput: "a") == .milliseconds(120))
        #expect(settings.calibration(forOutput: "b") == .milliseconds(500))
        #expect(settings.calibration(forOutput: "c") == .zero && settings.calibration(forOutput: nil) == .zero)
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: Data("{}".utf8)).rhythm == RhythmSettings())
    }
}

@Suite("Tap calibration")
struct TapCalibrationTests {
    private func outcome(_ offsets: [Double]) -> TapCalibration.Outcome? {
        let grid = BeatGrid(start: start, bpm: Double(TapCalibration.bpm))
        var calibration = TapCalibration()
        for (beat, offset) in offsets.enumerated() {
            calibration.handle(noteOnAt: grid.time(ofBeat: Double(beat)) + .seconds(offset), grid: grid)
        }
        return calibration.outcome
    }

    @Test("Finds a constant delay, small, early, or as long as Bluetooth's", arguments: [-40, 0, 25, 180, 420])
    func constant(milliseconds: Int) {
        let jitter = [0.012, -0.01, 0.004, -0.015, 0, 0.009]
        let taps = (0..<TapCalibration.totalTaps).map { Double(milliseconds) / 1000 + jitter[$0 % jitter.count] }
        guard case .offset(let found) = outcome(taps) else { Issue.record("no offset"); return }
        #expect(abs(found - milliseconds) <= 5)
    }

    @Test("The first taps and a stray one don't count")
    func strays() {
        var taps = Array(repeating: 0.1, count: TapCalibration.totalTaps)
        taps.replaceSubrange(0..<4, with: [0.3, 0.25, 0.0, 0.2])
        taps[9] = 0.4
        #expect(outcome(taps) == .offset(milliseconds: 100))
    }

    @Test("Uneven taps give no result, and too few none yet")
    func uneven() {
        #expect(outcome((0..<16).map { [0, 0.15, 0.3, 0.08][$0 % 4] }) == .uneven)
        #expect(outcome(Array(repeating: 0.1, count: 15)) == nil)
    }
}
