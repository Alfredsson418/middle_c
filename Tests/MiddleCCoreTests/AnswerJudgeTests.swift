import Testing
@testable import MiddleCCore

@Suite("Answer judge")
struct AnswerJudgeTests {
    @Test("Single note: the first note-on decides, any octave if allowed")
    func note() {
        var exact = AnswerJudge(.note(60, anyOctave: false))
        #expect(exact.handle(noteOn: 72) == .finished(correct: false))
        var any = AnswerJudge(.note(60, anyOctave: true))
        #expect(any.handle(noteOn: 72) == .finished(correct: true))
    }

    @Test("Chord: correct as soon as exactly the right keys are down, even if rolled")
    func chordEarly() {
        var judge = AnswerJudge(.chord([60, 64, 67], matching: .exactKeys))
        #expect(judge.handle(noteOn: 60) == .pending)
        #expect(judge.handle(noteOn: 67) == .pending)
        #expect(judge.handle(noteOn: 64) == .finished(correct: true))
    }

    @Test("Chord: a wrong key is judged on release, not before")
    func chordWrong() {
        var judge = AnswerJudge(.chord([60, 64, 67], matching: .exactKeys))
        #expect(judge.handle(noteOn: 60) == .pending)
        #expect(judge.handle(noteOn: 63) == .pending)
        #expect(judge.handle(noteOn: 67) == .pending)
        #expect(judge.handle(noteOff: 60) == .pending)
        #expect(judge.handle(noteOff: 63) == .pending)
        #expect(judge.handle(noteOff: 67) == .finished(correct: false))
        #expect(judge.played == [60, 63, 67])
    }

    @Test("Chord: a slip fixed before letting go still ends wrong (everything played counts)")
    func chordSlip() {
        var judge = AnswerJudge(.chord([60, 64], matching: .exactKeys))
        _ = judge.handle(noteOn: 60)
        _ = judge.handle(noteOn: 65)
        _ = judge.handle(noteOff: 65)
        #expect(judge.handle(noteOn: 64) == .pending)   // 60, 64 held, but 65 was played
        _ = judge.handle(noteOff: 60)
        #expect(judge.handle(noteOff: 64) == .finished(correct: false))
    }

    @Test("Chord by pitch class: any voicing; with a bass, the lowest note must match")
    func voicings() {
        var open = AnswerJudge(.chord([60, 64, 67], matching: .pitchClasses))
        _ = open.handle(noteOn: 55)
        _ = open.handle(noteOn: 64)
        #expect(open.handle(noteOn: 72) == .finished(correct: true))   // G3 E4 C5

        var inversion = AnswerJudge(.chord([60, 64, 67], matching: .pitchClassesWithBass(4)))
        _ = inversion.handle(noteOn: 60)
        _ = inversion.handle(noteOn: 64)
        #expect(inversion.handle(noteOn: 67) == .pending)                // root position: not yet right
        _ = inversion.handle(noteOff: 60)
        _ = inversion.handle(noteOff: 64)
        #expect(inversion.handle(noteOff: 67) == .finished(correct: false))
    }

    @Test("Sequence: wrong notes are flagged, the position stays, and the answer ends wrong")
    func sequence() {
        var judge = AnswerJudge(.sequence([60, 62, 64], anyOctave: false))
        #expect(judge.handle(noteOn: 60) == .step(note: 60, correct: true))
        #expect(judge.handle(noteOn: 63) == .step(note: 63, correct: false))
        #expect(judge.progress == 1)
        #expect(judge.handle(noteOn: 62) == .step(note: 62, correct: true))
        #expect(judge.handle(noteOn: 64) == .finished(correct: false))
        #expect(judge.mistakes == 1)

        var clean = AnswerJudge(.sequence([60, 62], anyOctave: true))
        _ = clean.handle(noteOn: 48)
        #expect(clean.handle(noteOn: 74) == .finished(correct: true))
    }

    @Test("Pitch-class set: any order, repeats ignored")
    func pitchClassSet() {
        var judge = AnswerJudge(.pitchClasses([0, 4, 7]))
        #expect(judge.handle(noteOn: 67) == .step(note: 67, correct: true))
        #expect(judge.handle(noteOn: 55) == .pending)                    // G again
        #expect(judge.handle(noteOn: 60) == .step(note: 60, correct: true))
        #expect(judge.handle(noteOn: 64) == .finished(correct: true))
    }
}

/// A chord item, to run chords through `Quiz`.
private struct ChordItem: QuizItem {
    let keys: Set<Int>
    var pitch: SpelledPitch { SpelledPitch(midi: keys.min()!) }
    var statsKey: String { "test:chord" }
    func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer { .chord(keys, matching: .exactKeys) }
}

@Suite("Quiz with multi-note answers")
struct MultiNoteQuizTests {
    let t0 = ContinuousClock.now

    private func event(_ kind: NoteEvent.Kind, _ note: UInt8, at ms: Int) -> NoteEvent {
        NoteEvent(kind: kind, midiNote: note, velocity: 80, timestamp: t0 + .milliseconds(ms), source: .debug)
    }

    @Test("A chord answer completes on the last key; the attempt records every key")
    func chord() {
        var quiz = Quiz<ChordItem>()
        quiz.present(ChordItem(keys: [60, 64, 67]), at: t0)
        #expect(quiz.handle(event(.on, 60, at: 400), acceptAnyOctave: false) == nil)
        #expect(quiz.handle(event(.on, 64, at: 420), acceptAnyOctave: false) == nil)
        let attempt = quiz.handle(event(.on, 67, at: 440), acceptAnyOctave: false)
        #expect(attempt?.isCorrect == true)
        #expect(attempt?.playedNotes == [60, 64, 67])
        #expect(attempt?.responseTime == .milliseconds(440))
    }

    @Test("Releases before the answer starts, or keys held from before, don't count")
    func staleInput() {
        var quiz = Quiz<ChordItem>()
        quiz.present(ChordItem(keys: [60, 64]), at: t0)
        #expect(quiz.handle(event(.off, 55, at: 100), acceptAnyOctave: false) == nil)
        #expect(quiz.handle(event(.on, 60, at: -50), acceptAnyOctave: false) == nil)
        #expect(quiz.judge == nil)
    }
}
