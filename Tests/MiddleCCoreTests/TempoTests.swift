import Foundation
import Testing
@testable import MiddleCCore

@Suite struct TempoTests {
    private let notes = [60, 62, 64, 65]
    private let grid = BeatGrid(start: .now, bpm: 60)

    /// Plays each key at a beat plus an offset, then lets the pattern run out.
    private func result(_ played: [(key: Int, beat: Double)], anyOctave: Bool = false) -> TempoResult {
        var run = RhythmRun(pattern: .steady(noteCount: notes.count), grid: grid)
        for (key, beat) in played {
            run.advance(to: grid.time(ofBeat: beat))
            run.handle(noteOnAt: grid.time(ofBeat: beat), key: key)
        }
        run.advance(to: grid.time(ofBeat: 6))
        return TempoResult(run: run, notes: notes, anyOctave: anyOctave)
    }

    @Test func everyNoteOnTheBeatIsClean() {
        let result = result([(60, 0), (62, 1), (64, 2), (65, 3)])
        #expect(result.marks == [.right, .right, .right, .right])
        #expect(result.isClean && result.mistakes == 0 && result.next == nil)
    }

    @Test func aWrongKeyCountsEvenOnTheBeat() {
        let result = result([(60, 0), (63, 1), (64, 2), (65, 3)])
        #expect(result.marks == [.right, .wrongKey, .right, .right])
        #expect(!result.isClean && result.mistakes == 1)
        #expect(result.summary == "3 right, 1 wrong key")
    }

    @Test func offTheBeatIsTheRightKeyAtTheWrongTime() {
        let result = result([(60, 0), (62, 0.8), (64, 2.15)])
        #expect(result.marks == [.right, .early, .late, .missed])
        #expect(result.marks[1]?.isRightKey == true)
        #expect(result.mistakes == 3)
    }

    @Test func octavesCountOnlyWhenAsked() {
        let played = [(key: 72, beat: 0.0), (74, 1), (76, 2), (77, 3)]
        #expect(result(played, anyOctave: true).isClean)
        #expect(result(played).marks.allSatisfy { $0 == .wrongKey })
    }

    @Test func theCursorIsOnTheNextNote() {
        var run = RhythmRun(pattern: .steady(noteCount: 4), grid: grid)
        #expect(TempoResult(run: run, notes: notes, anyOctave: false).next == 0)
        run.handle(noteOnAt: grid.time(ofBeat: 0), key: 60)
        #expect(TempoResult(run: run, notes: notes, anyOctave: false).next == 1)
    }

    @Test(arguments: 1...16) func steadyPatternsHaveOneNotePerBeat(count: Int) {
        let pattern = RhythmPattern.steady(noteCount: count)
        #expect(pattern.onsets.count == count)
        #expect(pattern.beatCount == (count + 3) / 4 * 4)
    }

    @Test func scaleDegreesNeedKeyAndTiming() throws {
        var settings = PracticeSettings()
        settings.scales.answerMode = .ascending
        let item = try #require(settings.scales.candidates().first)
        let keys = item.pitches.map(\.midiNumber)
        var run = RhythmRun(pattern: .steady(noteCount: keys.count), grid: grid)
        for (index, key) in keys.enumerated() {
            let beat = Double(index) + (index == 2 ? 0.2 : 0)
            run.advance(to: grid.time(ofBeat: beat))
            // The last tonic is wrong, which counts against degree 1.
            run.handle(noteOnAt: grid.time(ofBeat: beat), key: index == keys.count - 1 ? key + 1 : key)
        }
        let degrees = item.degreeResults(TempoResult(run: run, notes: keys, anyOctave: true))
        #expect(degrees.count == item.degreeCount)
        #expect(degrees.indices.filter { !degrees[$0] } == [0, 2])
    }

    @Test func aRevealedAttemptEndsTheQuestion() throws {
        let item = try #require(PracticeSettings().scales.candidates().first)
        var quiz = Quiz<ScaleItem>()
        quiz.present(item)
        let attempt = Quiz<ScaleItem>.Attempt(item: item, played: 60, playedNotes: [60], isCorrect: false, mistakes: 1,
                                              responseTime: .seconds(8), answeredAt: .now, tempo: result([(60, 0)]))
        quiz.reveal(attempt)
        #expect(quiz.phase == .revealed(attempt))
        #expect(quiz.attempts.count == 1)
    }

    @Test func settingsSurviveSavingAndMissingKeys() throws {
        var settings = PracticeSettings()
        settings.scales.tempo.isOn = true
        settings.sightReading.tempo.bpm = 84
        let copy = try JSONDecoder().decode(PracticeSettings.self, from: JSONEncoder().encode(settings))
        #expect(copy == settings)
        let old = try JSONDecoder().decode(SightReadingSettings.self, from: Data("{}".utf8))
        #expect(old.tempo == TempoSettings())
        let wild = try JSONDecoder().decode(TempoSettings.self, from: Data(#"{"bpm": 9000}"#.utf8))
        #expect(wild.bpm == MetronomeSettings.tempoRange.upperBound)
    }
}
