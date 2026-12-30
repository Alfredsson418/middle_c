import Foundation
import Testing
@testable import MiddleCCore

@Suite("Daily session on a learning path")
struct DailyPathTests {
    static let modes = ["noteID", "intervals", "sightReading", "rhythm", "scales", "chords", "keySignatures", "geography", "playBack", "firstTunes", "backing", "dynamics", "connection", "ornaments", "crossRhythm", "scalePractice"]
    static let stages = LearningPath.firstSteps.stages + LearningPath.producing.stages

    private func book(_ keys: some Sequence<String>) -> StatsBook {
        var book = StatsBook()
        for key in keys { book.entries[key, default: NoteStats()].record(isCorrect: true, responseTime: .seconds(1), at: .now) }
        return book
    }

    private func plan(_ step: PathStep, minutes: Int = 10, modes: [String] = modes, progress: PathProgress = PathProgress(),
                      book: StatsBook = StatsBook(), seed: UInt64 = 1) -> [DailyBlock] {
        var rng = SeededRandomNumberGenerator(seed: seed)
        return DailyPlanner().plan(minutes: minutes, modes: modes, following: step, stages: Self.stages, progress: progress,
                                   book: book, today: .now, calendar: .current, using: &rng)
    }

    @Test("A beginner gets the first lesson and its practice, nothing further on")
    func beginner() {
        let blocks = plan(.lesson("geography.groups", stage: "keys"))
        #expect(blocks == [DailyBlock(mode: "geography", minutes: 5, stage: "keys", lesson: "geography.groups"),
                           DailyBlock(mode: "geography", minutes: 5, stage: "keys")])
        #expect(plan(.lesson("geography.groups", stage: "keys"), modes: ["chords"]).count == 1)
        #expect(plan(.practice(stage: "keys")) == [DailyBlock(mode: "geography", minutes: 10, stage: "keys")])
    }

    @Test("The path's step comes first, then only modes the player has met, each once", arguments: 1...20 as ClosedRange<UInt64>)
    func met(seed: UInt64) {
        var progress = PathProgress()
        for id in ["keys", "bassClef", "trebleClef"] { progress.setKnown(true, LearningPath.stage(id: id)!) }
        let intervals = book(["intervals:3-up"])
        let blocks = plan(.practice(stage: "beats"), minutes: 15, progress: progress, book: intervals, seed: seed)
        #expect(blocks.first == DailyBlock(mode: "rhythm", minutes: 4, stage: "beats"))
        #expect(Set(blocks.map(\.mode)) == ["rhythm", "geography", "noteID", "intervals"])
        #expect(blocks.reduce(0) { $0 + $1.minutes } == 15)
        #expect(blocks.first { $0.mode == "noteID" }?.stage == "trebleClef")
        #expect(blocks.first { $0.mode == "intervals" }?.stage == nil)
    }

    @Test("A mode that was left out stays out, even when the path has come to it")
    func excluded() {
        let blocks = plan(.practice(stage: "beats"), modes: ["noteID", "chords"])
        #expect(Set(blocks.map(\.mode)) == ["noteID", "chords"] && blocks.allSatisfy { $0.stage == nil })
    }

    @Test("Your own settings once you've practised more than the paths ask")
    func setup() {
        func setup(_ mode: String, _ book: StatsBook, _ progress: PathProgress = PathProgress()) -> DailyPlanner.Setup? {
            DailyPlanner.setup(for: mode, stages: Self.stages, progress: progress, book: book)
        }
        #expect(setup("noteID", StatsBook()) == nil)
        let bass = LearningPath.stage(id: "bassClef")!.practice.statsKeys
        #expect(setup("noteID", book(bass)) == .stage("bassClef"))
        #expect(setup("noteID", book(bass.union(["noteID:bass:F#2"]))) == .own)
        #expect(setup("sightReading", book(["sightReading:C-major:bass"])) == .own)
        // A scale's degrees belong to it.
        let scales = LearningPath.stage(id: "majorScales")!
        var progress = PathProgress()
        progress.setKnown(true, scales)
        #expect(setup("scales", book(scales.practice.statsKeys.flatMap { [$0, $0 + ":3"] }), progress) == .stage("majorScales"))
    }

    @Test("Every step of every path is a block with a mode, also after saving")
    func blocks() throws {
        for stage in Self.stages {
            for step in stage.lessons.map({ PathStep.lesson($0, stage: stage.id) }) + [.practice(stage: stage.id)] {
                let block = DailyBlock(step: step, minutes: 3)
                // Technique has only lessons.
                #expect((Self.modes.contains(block.mode) || block.isLesson && block.mode == TechniqueLessons.mode) && block.stage == stage.id)
                #expect(try JSONDecoder().decode(DailyBlock.self, from: JSONEncoder().encode(block)) == block)
            }
        }
        let old = try JSONDecoder().decode(DailyBlock.self, from: Data(#"{"mode":"chords","minutes":3}"#.utf8))
        #expect(old == DailyBlock(mode: "chords", minutes: 3))
    }

    @Test("A lesson is done when it's read, not by answers")
    func lesson() {
        let now = ContinuousClock.now
        var session = DailySession(blocks: plan(.lesson("geography.groups", stage: "keys")), day: PracticeDay(.now, calendar: .current))!
        session.resume(at: now)
        session.record(mode: "geography", isCorrect: true, at: now + .seconds(1))
        #expect(session.results[0].answers == 0 && !session.isDone(0))
        session.finishLesson()
        #expect(session.isDone(0))
        session.advance(at: now + .seconds(2))
        session.finishLesson()
        #expect(!session.isDone(1))
        session.record(mode: "geography", isCorrect: false, at: now + .seconds(3))
        #expect(session.isDone(1))
    }

    @Test("Settings and progress from before default sensibly")
    func storage() throws {
        #expect(try JSONDecoder().decode(DailySettings.self, from: Data(#"{"minutes":5}"#.utf8)).followsPath)
        var settings = DailySettings()
        settings.followsPath = false
        #expect(try JSONDecoder().decode(DailySettings.self, from: JSONEncoder().encode(settings)) == settings)
        #expect(try !JSONDecoder().decode(PathProgress.self, from: Data(#"{"reached":["keys"]}"#.utf8)).isStarted)
        #expect(try JSONDecoder().decode(PathProgress.self, from: Data(#"{"known":["keys"]}"#.utf8)).isStarted)
    }
}
