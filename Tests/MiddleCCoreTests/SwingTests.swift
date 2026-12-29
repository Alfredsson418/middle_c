import Foundation
import Testing
@testable import MiddleCCore

@Suite("Swing")
struct SwingTests {
    private let start = ContinuousClock.now
    private let bars: [[RhythmFigure]] = [[.eighths, .offbeatEighth, .dottedQuarterEighth]]

    private func run(_ feel: RhythmFeel, playedAs played: [Double], bpm: Double = 60) -> RhythmRun {
        var run = RhythmRun(pattern: RhythmPattern(beatsPerBar: 4, bars: bars, feel: feel)!, grid: BeatGrid(start: start, bpm: bpm))
        for beat in played { run.handle(noteOnAt: start + .seconds(beat * 60 / bpm)) }
        run.advance(to: run.end + .seconds(1))
        return run
    }

    @Test("The beats stay put and what's between them comes late; it's written as ever")
    func onsets() {
        let straight = RhythmPattern(beatsPerBar: 4, bars: bars)!, swung = RhythmPattern(beatsPerBar: 4, bars: bars, feel: .swing)!
        #expect(straight.heardOnsets == [0, 0.5, 1.5, 2, 3.5] && swung.onsets == straight.onsets && swung != straight)
        let expected: [Double] = [0, 2.0 / 3, 5.0 / 3, 2, 11.0 / 3]
        #expect(zip(swung.heardOnsets, expected).allSatisfy { abs($0 - $1) < 1e-9 })
        #expect(BeatPlan(swung).onsets == swung.heardOnsets)
        for feel in RhythmFeel.allCases {
            let heard = (0...8).map { feel.heard(Double($0) / 4) }
            #expect(heard == heard.sorted() && Set(heard).count == heard.count && heard[4] == 1 && heard[8] == 2)
            let share = Double(feel.ratio.long) / Double(feel.ratio.long + feel.ratio.short)
            #expect(abs(feel.offbeat - share) < 1e-9)
        }
    }

    @Test("Swung playing is right with swing on, and even playing isn't; the other way round without")
    func judging() {
        let even = [0, 0.5, 1.5, 2, 3.5], swung = even.map(RhythmFeel.swing.heard)
        #expect(run(.swing, playedAs: swung).isClean && run(.swing, playedAs: swung).swingLean == nil)
        #expect(!run(.swing, playedAs: even).isClean && run(.swing, playedAs: even).swingLean == .tooEven)
        #expect(run(.swing, playedAs: [0, 0.82, 1.82, 2, 3.82]).swingLean == .tooLate)
        #expect(run(.straight, playedAs: even).isClean)
        #expect(!run(.straight, playedAs: swung).isClean && run(.straight, playedAs: swung).swingLean == nil)
        // The light one is nearer to both, and still not even.
        #expect(run(.light, playedAs: even.map(RhythmFeel.light.heard)).isClean)
        #expect(run(.light, playedAs: even).swingLean == .tooEven)
    }

    @Test("What swing changes has statistics of its own")
    func stats() {
        var book = StatsBook()
        book.record(run(.swing, playedAs: [0, 0.5, 1.5, 2, 3.5].map(RhythmFeel.swing.heard)), at: .now)
        #expect(Set(book.entries.keys) == ["rhythm:swing:eighths", "rhythm:swing:offbeatEighth", "rhythm:swing:dottedQuarterEighth"])
        #expect(book.entries.keys.allSatisfy { PracticeHistory.modeID(ofKey: $0) == "rhythm" })
        #expect(RhythmFigure.swung == [.eighths, .offbeatEighth, .dottedQuarterEighth, .eighthQuarterEighth])
        #expect(RhythmFigure.quarter.statsKey(.swing) == "rhythm:quarter" && RhythmFigure.eighths.statsKey(.straight) == "rhythm:eighths")
        #expect(Milestone.new(.init(book: book)).contains { $0.id == "firstSwing" })
        #expect(!Milestone.new(.init(book: book)).contains { $0.id == "masteringSwing" })
        for figure in RhythmFigure.swung {
            for _ in 0..<8 { book.entries[figure.statsKey(.swing), default: NoteStats()].record(isCorrect: true, responseTime: .milliseconds(5), at: .now) }
        }
        #expect(Milestone.new(.init(book: book)).contains { $0.id == "masteringSwing" })
    }

    @Test("Only levels with eighths and nothing shorter swing, and then there's always something to swing")
    func generating() throws {
        var rng = SeededRandomNumberGenerator(seed: 8)
        for level in RhythmLevel.allCases {
            for beats in RhythmSettings.beatsPerBarChoices {
                var settings = RhythmSettings()
                (settings.level, settings.feel, settings.beatsPerBar) = (level, .swing, beats)
                #expect(settings.heardFeel == (level.canSwing ? .swing : .straight))
                for _ in 0..<40 {
                    let pattern = settings.generator.pattern(stats: StatsBook(), excluding: nil, using: &rng)
                    #expect(settings.allows(pattern))
                    #expect(!level.canSwing || pattern.placed.contains { $0.figure.hasOffbeat })
                    var straight = settings
                    straight.feel = .straight
                    #expect(straight.allows(pattern) != level.canSwing)
                }
            }
        }
        var settings = RhythmSettings()
        settings.feel = .light
        #expect(try JSONDecoder().decode(RhythmSettings.self, from: JSONEncoder().encode(settings)) == settings)
        #expect(try JSONDecoder().decode(RhythmSettings.self, from: Data(#"{"level":"eighths"}"#.utf8)).feel == .straight)
    }

    @Test("MusicXML says it in words and for playing back")
    func export() {
        let swung = MusicXML.document(for: RhythmPattern(beatsPerBar: 4, bars: bars, feel: .swing)!, bpm: 90, title: "Swing")
        #expect(swung.contains(">Swing</words>") && swung.contains("<first>2</first>") && swung.contains("<second>1</second>"))
        #expect(!MusicXML.document(for: RhythmPattern(beatsPerBar: 4, bars: bars)!, bpm: 90, title: "Straight").contains("swing"))
    }
}
