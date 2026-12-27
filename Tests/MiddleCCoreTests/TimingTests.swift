import Foundation
import Testing
@testable import MiddleCCore

private let t0 = ContinuousClock.now

/// Equal to within a microsecond (tempos rarely divide evenly).
private func close(_ a: ContinuousClock.Instant, _ b: ContinuousClock.Instant) -> Bool { abs(a.duration(to: b).seconds) < 1e-6 }

@Suite("Beat grid")
struct BeatGridTests {
    let grid = BeatGrid(start: t0, bpm: 120)

    @Test("Beats and times convert both ways, before the start too")
    func conversion() {
        #expect(close(grid.time(ofBeat: 3), t0 + .milliseconds(1500)))
        #expect(close(grid.time(ofBeat: -4), t0 - .seconds(2)))
        for beat in [-2.5, 0, 0.75, 7, 1000.25] { #expect(abs(grid.beat(at: grid.time(ofBeat: beat)) - beat) < 1e-6) }
    }

    @Test("Next beat: a beat's own instant is that beat, just after it is the next")
    func nextBeat() {
        for bpm in [40.0, 97, 133, 208] {
            let grid = BeatGrid(start: t0, bpm: bpm)
            for beat in -4...50 {
                #expect(grid.nextBeat(at: grid.time(ofBeat: Double(beat))) == beat)
                #expect(grid.nextBeat(at: grid.time(ofBeat: Double(beat)) + .milliseconds(1)) == beat + 1)
            }
        }
    }

    @Test("A tempo change keeps the beat it happens on in place")
    func tempoChange() {
        let faster = grid.changingTempo(to: 180, atBeat: 8)
        #expect(close(faster.time(ofBeat: 8), grid.time(ofBeat: 8)))
        #expect(close(faster.time(ofBeat: 9), grid.time(ofBeat: 8) + .seconds(1.0 / 3)))
    }
}

@Suite("Rhythm judge")
struct RhythmJudgeTests {
    /// Quarter notes at 120: half a second apart.
    private func judge(_ beats: [Double] = [0, 1, 2, 3], bpm: Double = 120) -> RhythmJudge {
        RhythmJudge(beats: beats, grid: BeatGrid(start: t0, bpm: bpm))
    }

    private func timing(_ outcome: RhythmJudge.Outcome) -> RhythmJudge.Timing? {
        if case .hit(_, let hit) = outcome { hit.timing } else { nil }
    }

    @Test("On time, early, late, and the edges between them")
    func timings() {
        for (ms, expected) in [(0, RhythmJudge.Timing.onTime), (59, .onTime), (-59, .onTime), (61, .late), (-61, .early),
                               (199, .late), (-199, .early)] {
            var judge = judge()
            #expect(timing(judge.handle(noteOnAt: t0 + .milliseconds(500 + ms))) == expected, "\(ms) ms")
            #expect(judge.results[0] == .missed)
        }
    }

    @Test("Too far from any note is extra; so is a second note for the same one")
    func extras() {
        var judge = judge()
        #expect(judge.handle(noteOnAt: t0 + .milliseconds(240)) == .extra)
        #expect(timing(judge.handle(noteOnAt: t0 + .milliseconds(480))) == .onTime)
        #expect(judge.handle(noteOnAt: t0 + .milliseconds(530)) == .extra)
        #expect(judge.extras == 2)
        #expect(!judge.isClean)
    }

    @Test("Notes not played are missed once their time has passed")
    func missed() {
        var judge = judge([0, 1])
        judge.advance(to: t0 + .milliseconds(199))
        #expect(judge.results == [.pending, .pending])
        judge.advance(to: t0 + .milliseconds(201))
        #expect(judge.results == [.missed, .pending])
        #expect(!judge.isFinished)
        judge.advance(to: t0 + .seconds(1))
        #expect(judge.isFinished)
        #expect(judge.averageOffset == nil)
    }

    @Test("Fast notes: each played note goes to the nearest due one, and none is claimed twice")
    func fastNotes() {
        // Sixteenths at 120 are 125 ms apart, closer than the window. Played 50 ms late throughout.
        let beats = stride(from: 0.0, to: 2, by: 0.25).map { $0 }
        var judge = judge(beats)
        for (index, beat) in beats.enumerated() {
            guard case .hit(let hitIndex, let hit) = judge.handle(noteOnAt: t0 + .seconds(beat / 2) + .milliseconds(50)) else {
                Issue.record("note \(index) wasn't a hit")
                continue
            }
            #expect(hitIndex == index)
            #expect(hit.timing == .onTime)
        }
        #expect(judge.isFinished && judge.isClean)
        #expect(abs((judge.averageOffset?.seconds ?? 0) - 0.05) < 1e-6)
    }

    @Test("Average offset: negative when rushing")
    func rushing() {
        var judge = judge([0, 1])
        _ = judge.handle(noteOnAt: t0 - .milliseconds(80))
        _ = judge.handle(noteOnAt: t0 + .milliseconds(460))
        #expect(abs((judge.averageOffset?.seconds ?? 0) + 0.06) < 1e-6)
        #expect(!judge.isClean)
    }
}

@Suite("Event times")
struct EventTimeTests {
    @Test("An event stamped a moment ago gets its own time; nonsense falls back to arrival")
    func arrival() {
        #expect(NoteEvent.time(secondsBeforeArrival: 0.012, arrival: t0) == t0 - .seconds(0.012))
        #expect(NoteEvent.time(secondsBeforeArrival: 0, arrival: t0) == t0)
        #expect(NoteEvent.time(secondsBeforeArrival: -0.5, arrival: t0) == t0)      // in the future
        #expect(NoteEvent.time(secondsBeforeArrival: 90_000, arrival: t0) == t0)    // no real timestamp
        #expect(NoteEvent.time(secondsBeforeArrival: .nan, arrival: t0) == t0)
    }
}

@Suite("Metronome settings")
struct MetronomeSettingsTests {
    @Test("Accents fall on the first beat of each bar, count-in included")
    func accents() {
        var settings = MetronomeSettings()
        settings.beatsPerBar = 3
        #expect((-3...6).filter(settings.isAccented) == [-3, 0, 3, 6])
        settings.beatsPerBar = 1
        #expect(!(0...6).contains(where: settings.isAccented))
    }

    @Test("Loads with defaults, clamps, round-trips")
    func decoding() throws {
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: Data("{}".utf8)).metronome == MetronomeSettings())
        let odd = try JSONDecoder().decode(MetronomeSettings.self, from: Data(#"{"bpm":900,"beatsPerBar":0,"volume":7}"#.utf8))
        #expect(odd.bpm == 208 && odd.beatsPerBar == 4 && odd.volume == 1)
        var settings = PracticeSettings()
        settings.metronome.bpm = 132
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: JSONEncoder().encode(settings)) == settings)
    }
}
