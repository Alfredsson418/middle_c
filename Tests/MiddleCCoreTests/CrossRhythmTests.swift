import Foundation
import Testing
@testable import MiddleCCore

@Suite("Two against three")
struct CrossRhythmTests {
    private let start = ContinuousClock.now

    /// Plays the written notes, each hand's moved by so many beats.
    private func run(_ rhythm: CrossRhythm, bpm: Double = 50, move: (CrossRhythm.Hand, Int, Double) -> Double? = { _, _, beat in beat }) -> CrossRun {
        var run = CrossRun(rhythm, grid: BeatGrid(start: start, bpm: bpm))
        let taps = CrossRhythm.Hand.allCases.flatMap { hand in
            rhythm.pattern(hand).onsets.enumerated().compactMap { index, beat in move(hand, index, beat).map { (beat: $0, key: hand == .right ? 72 : 48) } }
        }
        for tap in taps.sorted(by: { $0.beat < $1.beat }) { run.handle(noteOnAt: run.grid.time(ofBeat: tap.beat), key: tap.key) }
        run.advance(to: run.end + .seconds(1))
        return run
    }

    @Test("What's written, what's heard and what's said agree", arguments: CrossRhythm.allCases)
    func agree(rhythm: CrossRhythm) {
        let item = CrossRhythmItem(rhythm)
        // The staff has every onset of both hands.
        let staff = SongPassage(item.score).moments
        #expect(staff.count == item.moments.count)
        for (written, moment) in zip(staff, item.moments) {
            #expect(Set(written.keys) == Set(moment.keys))
            #expect(abs(Double(written.tick) / 12 - moment.beat) < 0.01)
        }
        // The first group is in the order that's said, and as tight as `gap` says.
        let words = rhythm.order.lowercased().components(separatedBy: " – ")
        #expect(item.moments.prefix(words.count).map { $0.keys.count == 2 ? "together" : $0.keys == [CrossRhythmItem.rightKey] ? "right" : "left" } == words)
        let gaps = zip(item.moments, item.moments.dropFirst()).map { $1.beat - $0.beat }
        #expect(abs(gaps.min()! - rhythm.gap) < 0.01)
    }

    @Test("Only bars with a cross rhythm are spaced true to time")
    func crossedBars() {
        #expect(CrossRhythm.allCases.allSatisfy { CrossRhythmItem($0).score.crossedBars == [0, 1] })
        #expect(ScoreIllustration(right: "E4't F't G't E- E | E4't F't G't E- E", left: "C4 C C C | C4' C' C C C").score.crossedBars == [1])
    }

    @Test("Played as written it's clean, a little off too", arguments: CrossRhythm.allCases)
    func clean(rhythm: CrossRhythm) {
        #expect(run(rhythm).isClean && run(rhythm).isSettled)
        #expect(run(rhythm) { _, index, beat in beat + (index % 2 == 0 ? 0.02 : -0.02) }.isClean)
    }

    @Test("The hand with two notes giving in is noticed, and said", arguments: [CrossRhythm.wideThreeRight, .wideThreeLeft, .threeRight, .threeLeft])
    func givingIn(rhythm: CrossRhythm) {
        let slower: CrossRhythm.Hand = rhythm.parts.right == 2 ? .right : .left
        let others = rhythm.pattern(slower == .right ? .left : .right).onsets
        let run = run(rhythm) { hand, _, beat in
            guard hand == slower, !others.contains(where: { abs($0 - beat) < 0.01 }) else { return beat }
            return beat + rhythm.gap
        }
        #expect(!run.isClean && run.gaveIn == slower)
        #expect(run.text.contains(slower == .right ? "right hand gave in" : "left hand gave in"))
    }

    @Test("One hand alone is said, not judged as slips")
    func oneHand() {
        let run = run(.threeRight) { hand, _, beat in hand == .right ? beat : nil }
        #expect(!run.isClean && run.right.isClean && run.text.hasPrefix("Only the right hand"))
    }

    @Test("However slack the setting, the other hand's place isn't on time", arguments: CrossRhythm.allCases)
    func tolerance(rhythm: CrossRhythm) {
        for bpm in [40.0, 80, 160] {
            let run = CrossRun(rhythm, grid: BeatGrid(start: start, bpm: bpm), tolerance: .milliseconds(90))
            #expect(run.right.judge.tolerance.seconds < run.grid.beatDuration.seconds * rhythm.gap / 2)
        }
    }

    @Test("The first one has room, then they vary, and stats go under the mode")
    func settingsAndStats() throws {
        var rng = SeededRandomNumberGenerator(seed: 3), book = StatsBook()
        let settings = CrossRhythmSettings()
        let first = settings.next(stats: book, excluding: nil, using: &rng)
        #expect(first?.rhythm == .wideThreeRight)
        book.record(run(.wideThreeRight), at: .now)
        #expect(book[CrossRhythmItem(.wideThreeRight)]?.attempts == 1)
        #expect(settings.next(stats: book, excluding: first, using: &rng) != first)
        let read = try JSONDecoder().decode(CrossRhythmSettings.self, from: Data(#"{"rhythms":["fourLeft","fiveRight"],"bpm":9999}"#.utf8))
        #expect(read.rhythms == [.fourLeft] && MetronomeSettings.tempoRange.contains(read.bpm))
    }
}
