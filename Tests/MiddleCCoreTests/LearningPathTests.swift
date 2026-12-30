import Foundation
import Testing
@testable import MiddleCCore

@Suite("Learning paths")
struct LearningPathTests {
    static let stages = LearningPath.all.flatMap(\.stages)

    private func mastered(_ keys: some Sequence<String>) -> StatsBook {
        var book = StatsBook()
        for key in keys {
            var stats = NoteStats()
            for _ in 0..<8 { stats.record(isCorrect: true, responseTime: key.hasPrefix("rhythm:") || key.hasPrefix("scalePractice:") ? .milliseconds(10) : .seconds(1), at: .now) }
            book.entries[key] = stats
        }
        return book
    }

    @Test("Lessons exist and come once in a path; stages have their own ids")
    func lessons() {
        let ids = Set(LessonTests.allLessons.map(\.id))
        for path in LearningPath.all {
            let lessons = path.stages.flatMap(\.lessons)
            #expect(lessons.allSatisfy(ids.contains), "\(lessons.filter { !ids.contains($0) })")
            #expect(Set(lessons).count == lessons.count)
            // Not again after the shared start either.
            if path.id != LearningPath.firstSteps.id {
                #expect(Set(lessons).isDisjoint(with: LearningPath.firstSteps.stages.flatMap(\.lessons)))
            }
        }
        // A stage in two paths is the same stage in both.
        for (id, same) in Dictionary(grouping: Self.stages, by: \.id) {
            #expect(same.allSatisfy { $0.lessons == same[0].lessons && $0.practice.statsKeys == same[0].practice.statsKeys }, "\(id)")
        }
    }

    /// So a new lesson isn't forgotten. One that really has no place on a path goes in `leftOut`, with the reason.
    @Test("Every piano lesson is on a path")
    func everyLesson() {
        let leftOut: Set<String> = []
        let onPaths = Set(Self.stages.flatMap(\.lessons))
        let piano = Set(LessonTests.allLessons.map(\.id)).subtracting(DrumLessons.all.map(\.id))
        #expect(piano.subtracting(onPaths) == leftOut)
    }

    @Test("Each goal is a reasonable amount, all in the practice's own mode, whatever the player's settings")
    func goals() {
        for stage in Self.stages {
            let keys = stage.practice.statsKeys
            #expect((3...26).contains(keys.count), "\(stage.id): \(keys.count)")
            #expect(keys.allSatisfy { PracticeHistory.modeID(ofKey: $0) == stage.practice.mode })
            var odd = PracticeSettings()
            odd.clefSetting = .grand
            odd.noteSet = .custom
            odd.includeAccidentals = true
            odd.trebleRange.preset = .twoLedgerLines
            odd.geography.octaveMode = .given
            odd.geography.includeRareSpellings = true
            odd.scales.maxAccidentals = 7
            odd.chords.blackKeyRoots = true
            odd.chords.presentations = [.staff]
            odd.playBack.includeBlackKeys = true
            odd.rhythm.level = .sixteenths
            odd.rhythm.feel = .light
            odd.sightReading.hands = .together
            odd.sightReading.rhythm = .offbeats
            odd.rhythm.beatsPerBar = 3
            odd.intervals.numbers = [8]
            odd.intervals.includeAccidentals = true
            odd.keySignatures.maxAccidentals = 7
            odd.keySignatures.alteredNotesOnly = true
            odd.sightReading.clef = .treble
            odd.sightReading.length = .long
            odd.chords.inversions = true
            odd.playBack.exercise = .chord
            odd.playBack.chordQualities = [.augmented]
            odd.namesFade = false
            odd.firstTunes.hand = .chords
            odd.firstTunes.level = .all
            odd.backing.level = .twoChords
            odd.backing.shape = .close
            odd.dynamics.shapings = [.soft]
            odd.connection.joinings = [.staccato]
            odd.ornaments.kinds = [.turn]
            odd.crossRhythm.rhythms = [.fourLeft]
            odd.scalePractice.types = [.blues]
            odd.scalePractice.octaves = 2
            odd.scalePractice.figures = [.brokenChords]
            odd.scalePractice.hands = [.left]
            odd.volume = 0.3
            let settings = stage.practice.settings(from: odd)
            #expect(settings.statsKeys(ofMode: stage.practice.mode) == keys, "\(stage.id)")
            #expect(settings.volume == 0.3)
        }
    }

    @Test("Songs suggested for a stage come with the app, once in a path, and have what the stage is about")
    func songs() throws {
        for path in LearningPath.all {
            let ids = path.stages.flatMap(\.songs)
            #expect(Set(ids).count == ids.count)
            #expect(ids.allSatisfy { id in IncludedSong.all.contains { $0.id == id } }, "\(ids)")
        }
        func scores(_ stage: String) throws -> [Score] {
            try LearningPath.stage(id: stage)!.songs.map { id in try IncludedSong.all.first { $0.id == id }!.song().score }
        }
        #expect(try scores("compound").allSatisfy { $0.beatUnit == 8 && $0.beatsPerBar == 6 })
        #expect(try scores("triplets").allSatisfy { $0.events.contains { $0.symbol.isTriplet } })
        // The path leads through all three levels.
        let levels = LearningPath.goingFurther.stages.flatMap(\.songs).compactMap { id in IncludedSong.all.first { $0.id == id }?.level }
        #expect(Set(levels) == Set(IncludedSong.Level.allCases) && levels.last == .hard)
    }

    @Test("Each goal adds something to the ones before")
    func builds() {
        for path in LearningPath.all {
            var before: Set<String> = []
            for stage in (path.id == LearningPath.firstSteps.id ? [] : LearningPath.firstSteps.stages) + path.stages {
                #expect(!stage.practice.progress(in: mastered(before)).isReached, "\(path.id) \(stage.id)")
                before.formUnion(stage.practice.statsKeys)
            }
        }
    }

    @Test("Melodies come in the stage's keys and length, whatever was set before")
    func melodies() throws {
        var rng = SeededRandomNumberGenerator(seed: 3)
        var odd = PracticeSettings()
        odd.trebleRange.preset = .custom
        odd.keySignatures.maxAccidentals = 7
        for stage in Self.stages where stage.practice.mode == "sightReading" {
            let settings = stage.practice.settings(from: odd)
            #expect(settings.sightReading.hands == (stage.id == "bothHandsReading" ? .turns : stage.id == "bothHandsTogether" ? .together : .one))
            for _ in 0..<30 {
                let phrase = try #require(settings.nextPhrase(stats: StatsBook(), excluding: nil, using: &rng))
                #expect(settings.allows(phrase) && stage.practice.statsKeys.contains(phrase.statsKey))
            }
        }
    }

    @Test("Most of it is enough, and only what's known counts")
    func progress() {
        let practice = LearningPath.stage(id: "bassClef")!.practice
        let keys = practice.statsKeys.sorted()
        #expect(keys.count == 9)
        #expect(practice.progress(in: StatsBook()) == PathGoal(known: 0, total: 9))
        #expect(!practice.progress(in: mastered(keys.prefix(7))).isReached)
        #expect(practice.progress(in: mastered(keys.prefix(8))).isReached)
        var once = StatsBook()
        for key in keys { once.entries[key, default: NoteStats()].record(isCorrect: false, responseTime: .seconds(1), at: .now) }
        #expect(practice.progress(in: once).known == 0)
        // Two quick answers may be luck; the third counts.
        var few = StatsBook()
        for round in 1...3 {
            for key in keys { few.entries[key, default: NoteStats()].record(isCorrect: true, responseTime: .seconds(1), at: .now) }
            #expect(practice.progress(in: few).known == (round < 3 ? 0 : 9))
        }
    }

    @Test("Lessons first, then practice, then the next stage; known stages are passed over")
    func order() {
        let stages = LearningPath.firstSteps.stages
        var progress = PathProgress()
        var lessons: Set<String> = []
        #expect(progress.next(in: stages, lessons: lessons) == .lesson("geography.groups", stage: "keys"))
        lessons = ["geography.groups", "geography.cAndF"]
        #expect(progress.next(in: stages, lessons: lessons) == .practice(stage: "keys"))
        progress.update(stages, book: mastered(stages[0].practice.statsKeys))
        #expect(progress.isDone(stages[0], lessons: lessons) && progress.reached == ["keys"])
        // A later slip doesn't undo it.
        progress.update(stages, book: StatsBook())
        #expect(progress.next(in: stages, lessons: lessons) == .lesson("technique.sitting", stage: "firstTunes"))
        progress.setKnown(true, stages[1])
        #expect(progress.next(in: stages, lessons: lessons) == .lesson("noteID.staff", stage: "bassClef"))
        progress.setKnown(false, stages[1])
        #expect(progress.next(in: stages, lessons: lessons)?.stage == "firstTunes")
        for stage in stages { progress.setKnown(true, stage) }
        #expect(progress.next(in: stages, lessons: []) == nil)
    }

    @Test("The percentage counts lessons, practice on its way and known stages, and is 100 only at the end")
    func percent() {
        let path = LearningPath.firstSteps
        // 15 lessons and 9 practices.
        #expect(path.stages.reduce(0) { $0 + $1.lessons.count + 1 } == 24)
        var progress = PathProgress()
        #expect(progress.percent(of: path, lessons: [], book: StatsBook()) == 0)
        #expect(progress.percent(of: path, lessons: ["geography.groups"], book: StatsBook()) == 4)
        // Four of the eight bass notes needed: half a practice.
        let some = mastered(LearningPath.stage(id: "bassClef")!.practice.statsKeys.sorted().prefix(4))
        #expect(progress.percent(of: path, lessons: [], book: some) == 2)
        for stage in path.stages.dropLast() { progress.setKnown(true, stage) }
        #expect(progress.percent(of: path, lessons: [], book: StatsBook()) == 91)
        let last = path.stages.last!
        #expect(progress.percent(of: path, lessons: Set(last.lessons), book: StatsBook()) == 95)
        progress.setKnown(true, last)
        #expect(progress.percent(of: path, lessons: [], book: StatsBook()) == 100)
        #expect(progress.percent(of: .producing, lessons: [], book: StatsBook()) == 0)
    }

    @Test("Progress survives saving")
    func storage() throws {
        var progress = PathProgress()
        progress.setKnown(true, LearningPath.firstSteps.stages[0])
        progress.chosen = LearningPath.producing.id
        progress.update(LearningPath.producing.stages, book: mastered(LearningPath.producing.stages[2].practice.statsKeys))
        #expect(progress.reached == ["majorScales"])
        #expect(try JSONDecoder().decode(PathProgress.self, from: JSONEncoder().encode(progress)) == progress)
        #expect(try JSONDecoder().decode(PathProgress.self, from: Data("{}".utf8)) == PathProgress())
    }
}
