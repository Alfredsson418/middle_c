import Foundation
import Testing
@testable import MiddleCCore

@Suite("Timed sprint")
struct SprintTests {
    private let item = PracticeItem(pitch: .middleC, clef: .treble)
    private let t0 = ContinuousClock.now

    private func attempt(correct: Bool, at seconds: Double) -> QuizSession.Attempt {
        QuizSession.Attempt(item: item, played: correct ? 60 : 61, isCorrect: correct,
                            responseTime: .seconds(1), answeredAt: t0 + .seconds(seconds))
    }

    @Test("Counts only answers inside the window")
    func window() {
        var sprint = Sprint(key: "k", startsAt: t0, duration: .seconds(60))
        sprint.record(attempt(correct: true, at: -0.5))
        sprint.record(attempt(correct: true, at: 1))
        sprint.record(attempt(correct: false, at: 30))
        sprint.record(attempt(correct: true, at: 59.9))
        sprint.record(attempt(correct: true, at: 60))
        #expect(sprint.correct == 2)
        #expect(sprint.wrong == 1)
    }

    @Test("Time left stays at the full duration during the countdown and stops at zero")
    func remaining() {
        let sprint = Sprint(key: "k", startsAt: t0 + .seconds(3), duration: .seconds(60))
        #expect(sprint.remaining(at: t0) == .seconds(60))
        #expect(!sprint.hasStarted(at: t0))
        #expect(sprint.remaining(at: t0 + .seconds(33)) == .seconds(30))
        #expect(sprint.remaining(at: t0 + .seconds(100)) == .zero)
        #expect(sprint.isOver(at: t0 + .seconds(63)))
    }

    @Test("Best: more correct wins, then fewer wrong; an empty sprint never counts")
    func best() {
        let date = Date()
        var book = StatsBook()
        #expect(book.recordSprint(SprintResult(correct: 0, wrong: 3, date: date), key: "k") == nil)
        #expect(book.sprintBests["k"] == nil)
        book.recordSprint(SprintResult(correct: 20, wrong: 3, date: date), key: "k")
        book.recordSprint(SprintResult(correct: 18, wrong: 0, date: date), key: "k")
        #expect(book.sprintBests["k"]?.correct == 20)
        let previous = book.recordSprint(SprintResult(correct: 20, wrong: 1, date: date), key: "k")
        #expect(previous?.wrong == 3)
        #expect(book.sprintBests["k"]?.wrong == 1)
    }

    @Test("Bests are kept apart per configuration; landmarks ignore the accidentals toggle")
    func keys() {
        var a = PracticeSettings()
        var b = a
        b.includeAccidentals.toggle()
        #expect(a.sprintKey != b.sprintKey)
        a.noteSet = .landmarks
        b.noteSet = .landmarks
        #expect(a.sprintKey == b.sprintKey)
    }

    @Test("A stats file from before sprints still loads")
    func oldFile() throws {
        let json = #"{"version":1,"entries":{"bass:C3":{"attempts":2,"correct":1}}}"#
        let book = try JSONDecoder().decode(StatsBook.self, from: Data(json.utf8))
        #expect(book.entries["noteID:bass:C3"]?.attempts == 2)
        #expect(book.migratedFromVersion == 1)
        #expect(book.version == StatsBook.currentVersion)
        #expect(book.sprintBests.isEmpty)
    }
}
