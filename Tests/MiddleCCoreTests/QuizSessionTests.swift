import Foundation
import Testing
@testable import MiddleCCore

private func item(_ pitch: String, _ clef: Clef = .treble) -> PracticeItem {
    PracticeItem(pitch: SpelledPitch(pitch)!, clef: clef)
}

private func on(_ note: UInt8, at time: ContinuousClock.Instant) -> NoteEvent {
    NoteEvent(kind: .on, midiNote: note, velocity: 100, timestamp: time, source: .debug)
}

private func off(_ note: UInt8, at time: ContinuousClock.Instant) -> NoteEvent {
    NoteEvent(kind: .off, midiNote: note, velocity: 0, timestamp: time, source: .debug)
}

@Suite("Quiz session")
struct QuizSessionTests {
    let t0 = ContinuousClock.now

    @Test("Correct answer: recorded with response time, then revealed")
    func correct() throws {
        var quiz = QuizSession()
        quiz.present(item("C4"), at: t0)
        let result = quiz.handle(on(60, at: t0 + .milliseconds(1250)), acceptAnyOctave: false)
        let attempt = try #require(result)
        #expect(attempt.isCorrect)
        #expect(attempt.responseTime == .milliseconds(1250))
        #expect(quiz.phase == .revealed(attempt))
        #expect(quiz.currentItem == item("C4"))
    }

    @Test("Wrong answer records the played note")
    func wrong() throws {
        var quiz = QuizSession()
        quiz.present(item("C4"), at: t0)
        let result = quiz.handle(on(62, at: t0 + .seconds(1)), acceptAnyOctave: false)
        let attempt = try #require(result)
        #expect(!attempt.isCorrect)
        #expect(attempt.played == 62)
    }

    @Test("Enharmonic key counts: the C♯ key answers a written D♭")
    func enharmonic() {
        var quiz = QuizSession()
        quiz.present(item("Db4"), at: t0)
        #expect(quiz.handle(on(61, at: t0 + .seconds(1)), acceptAnyOctave: false)?.isCorrect == true)
    }

    @Test("Octave: wrong by default, accepted with any-octave")
    func octave() {
        var exact = QuizSession()
        exact.present(item("G3", .bass), at: t0)
        #expect(exact.handle(on(67, at: t0 + .seconds(1)), acceptAnyOctave: false)?.isCorrect == false)

        var any = QuizSession()
        any.present(item("G3", .bass), at: t0)
        #expect(any.handle(on(67, at: t0 + .seconds(1)), acceptAnyOctave: true)?.isCorrect == true)
    }

    @Test("Note-offs never answer")
    func noteOffIgnored() {
        var quiz = QuizSession()
        quiz.present(item("C4"), at: t0)
        #expect(quiz.handle(off(60, at: t0 + .seconds(1)), acceptAnyOctave: false) == nil)
        #expect(quiz.attempts.isEmpty)
    }

    @Test("Only the first note-on counts; input during the reveal is ignored")
    func firstNoteOnly() {
        var quiz = QuizSession()
        quiz.present(item("C4"), at: t0)
        _ = quiz.handle(on(62, at: t0 + .seconds(1)), acceptAnyOctave: false)
        #expect(quiz.handle(on(60, at: t0 + .seconds(2)), acceptAnyOctave: false) == nil)
        #expect(quiz.attempts.count == 1)
    }

    @Test("Events stamped before the note appeared are ignored")
    func staleEvents() {
        var quiz = QuizSession()
        quiz.present(item("C4"), at: t0)
        #expect(quiz.handle(on(60, at: t0 - .milliseconds(5)), acceptAnyOctave: false) == nil)
    }

    @Test("Nothing is answered before a note is presented")
    func idle() {
        var quiz = QuizSession()
        #expect(quiz.handle(on(60, at: t0), acceptAnyOctave: false) == nil)
    }

    @Test("Session stats: accuracy, and average time over correct answers only")
    func stats() {
        var quiz = QuizSession()
        #expect(quiz.accuracy == nil)
        #expect(quiz.averageCorrectResponseTime == nil)
        let answers: [(target: String, played: UInt8, ms: Int)] = [("C4", 60, 1000), ("D4", 60, 300), ("E4", 64, 2000)]
        var t = t0
        for answer in answers {
            quiz.present(item(answer.target), at: t)
            _ = quiz.handle(on(answer.played, at: t + .milliseconds(answer.ms)), acceptAnyOctave: false)
            t += .seconds(5)
        }
        #expect(quiz.correctCount == 2)
        #expect(quiz.accuracy == 2.0 / 3.0)
        #expect(quiz.averageCorrectResponseTime == .milliseconds(1500))
    }

    @Test func reset() {
        var quiz = QuizSession()
        quiz.present(item("C4"), at: t0)
        _ = quiz.handle(on(60, at: t0 + .seconds(1)), acceptAnyOctave: false)
        quiz.reset()
        #expect(quiz.attempts.isEmpty)
        #expect(quiz.phase == .idle)
    }

    @Test("Driven end to end by the fake input source")
    @MainActor
    func withFakeInput() async throws {
        let fake = FakeInputSource()
        var quiz = QuizSession()
        quiz.present(item("A3", .bass), at: .now)
        fake.tap(57)
        fake.stop()
        var attempt: QuizSession.Attempt?
        for await event in fake.events {
            attempt = quiz.handle(event, acceptAnyOctave: false) ?? attempt
        }
        #expect(try #require(attempt).isCorrect)
    }
}

@Suite("Note selection")
struct NoteSelectionTests {
    @Test("Never repeats the previous item")
    func noRepeat() {
        var rng = SeededRandomNumberGenerator(seed: 42)
        let candidates = ["C4", "D4", "E4"].map { item($0) }
        var previous: PracticeItem?
        for _ in 0..<500 {
            let next = NoteSelection.uniform(from: candidates, excluding: previous, using: &rng)
            #expect(next != nil && next != previous)
            previous = next
        }
    }

    @Test("A single candidate may repeat; no candidates gives nil")
    func edgeCases() {
        var rng = SeededRandomNumberGenerator(seed: 1)
        #expect(NoteSelection.uniform(from: [item("C4")], excluding: item("C4"), using: &rng) == item("C4"))
        #expect(NoteSelection.uniform(from: [], excluding: nil, using: &rng) == nil)
    }

    @Test("Seeded RNG is deterministic")
    func deterministic() {
        var a = SeededRandomNumberGenerator(seed: 7)
        var b = SeededRandomNumberGenerator(seed: 7)
        #expect((0..<10).map { _ in a.next() } == (0..<10).map { _ in b.next() })
    }
}

@Suite("Practice settings")
struct PracticeSettingsTests {
    @Test("Grand staff draws candidates from both clefs' ranges")
    func grandStaff() {
        var settings = PracticeSettings()
        settings.clefSetting = .grand
        let clefs = Set(settings.candidates().map(\.clef))
        #expect(clefs == [.treble, .bass])
    }

    @Test("Custom range is used only when selected, and kept when switching away")
    func customRange() {
        var settings = PracticeSettings()
        settings.clefSetting = .bass
        let custom = NoteRange(low: SpelledPitch("C3")!, high: SpelledPitch("E3")!)
        settings.bassRange = RangeSetting(preset: .custom, custom: custom)
        #expect(settings.candidates().map(\.pitch.id) == ["C3", "D3", "E3"])
        settings.bassRange.preset = .staffOnly
        #expect(settings.candidates().count == 9)
        #expect(settings.bassRange.custom == custom)
    }

    @Test("Older saved settings with missing keys decode with defaults")
    func forwardCompatible() throws {
        let json = #"{"clefSetting":"treble","acceptAnyOctave":true}"#
        let decoded = try JSONDecoder().decode(PracticeSettings.self, from: Data(json.utf8))
        #expect(decoded.clefSetting == .treble)
        #expect(decoded.acceptAnyOctave)
        #expect(decoded.delayAfterWrong == PracticeSettings().delayAfterWrong)
    }

    @Test("Round-trips through JSON")
    func roundTrip() throws {
        var settings = PracticeSettings()
        settings.includeAccidentals = true
        settings.octaveNaming = .yamaha
        let data = try JSONEncoder().encode(settings)
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: data) == settings)
    }
}
