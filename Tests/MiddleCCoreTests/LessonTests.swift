import Testing
@testable import MiddleCCore

@Suite("Lessons")
struct LessonTests {
    static let allLessons = NoteIdentificationLessons.all + KeyboardGeographyLessons.all + PlayBackLessons.all
        + IntervalLessons.all + ScaleLessons.all + ChordLessons.all + KeySignatureLessons.all + SightReadingLessons.all
        + RhythmLessons.all + ScalePracticeLessons.all + DrumLessons.all + FirstTunesLessons.all + BackingLessons.all + DynamicsLessons.all + ConnectionLessons.all + OrnamentLessons.all + CrossRhythmLessons.all + TechniqueLessons.all

    @Test("Lines and spaces are named from the bottom")
    func names() {
        #expect(StaffPositionName.name(of: 0) == "1st line")
        #expect(StaffPositionName.name(of: 8) == "5th line")
        #expect(StaffPositionName.name(of: 1) == "1st space")
        #expect(StaffPositionName.name(of: 5) == "3rd space")
        #expect(StaffPositionName.name(of: -1) == "space below the staff")
        #expect(StaffPositionName.name(of: 10) == "ledger line above the staff")
        #expect(StaffPositionName.line(2) == 2)
        #expect(StaffPositionName.space(3) == 5)
    }

    @Test("Click tasks need the exact position")
    func clickTask() {
        let task = LessonTask.clickStaff(position: 2)
        #expect(task.isSolved(byClicking: 2))
        #expect(!task.isSolved(byClicking: 3))
    }

    @Test("Every lesson is well formed", arguments: allLessons)
    func wellFormed(_ lesson: Lesson) {
        #expect(!lesson.steps.isEmpty)
        for step in lesson.steps {
            #expect(!step.text.isEmpty)
            switch step.task {
            case .clickStaff(let position):
                #expect(StaffPositionName.clickable.contains(position), "unclickable task in \(lesson.id)")
                #expect(step.staff != nil, "a click task needs a staff")
            case .playInOrder(let keys):
                #expect(!keys.isEmpty, "\(lesson.id): a task with nothing to play")
            case .play(let keys), .playEach(let keys):
                #expect(!keys.isEmpty, "\(lesson.id): a task with nothing to play")
            case .playMoments(let moments):
                #expect(!moments.isEmpty && !moments.contains([]), "\(lesson.id): a task with nothing to play")
            case .playRhythm:
                #expect(step.rhythm?.pattern.onsets.first == 0, "\(lesson.id): a rhythm to play starts on the first beat")
            case .hitPads(let pieces):
                #expect(!pieces.isEmpty, "\(lesson.id): a task with nothing to hit")
                #expect(PadLayout.generalMIDI.pieces.isSuperset(of: pieces))
                if let groove = step.groove {
                    #expect(pieces == groove.hits.map(\.piece), "\(lesson.id): what's hit is what the grid shows")
                    #expect(Set(groove.hits.map(\.step)).count == groove.hits.count, "\(lesson.id): hits to play in order don't fall together")
                }
            case .pressPedal, nil: break
            }
            if let rhythm = step.rhythm { checkLabels(rhythm, in: lesson) }
            // Illustrations stay within two ledger lines, so they fit the drawing.
            for position in step.staff?.positions ?? [] {
                #expect((-4...12).contains(position), "\(lesson.id): position \(position) won't fit")
            }
        }
        for key in lesson.keys {
            #expect((21...108).contains(key), "\(lesson.id): key \(key) isn't on an 88-key piano")
        }
    }

    /// Labels written by hand: one per note.
    private func checkLabels(_ rhythm: RhythmIllustration, in lesson: Lesson) {
        guard case .notes(let labels) = rhythm.labels else { return }
        #expect(labels.count == rhythm.pattern.onsets.count, "\(lesson.id): a label per note")
    }

    @Test("Grid steps written under a rhythm are the steps its notes fall on")
    func gridSteps() {
        for rhythm in RhythmLessons.grid.steps.compactMap(\.rhythm) + [RhythmLessons.grid.cheatSheet?.rhythm].compactMap({ $0 }) {
            #expect(rhythm.labels == .notes(rhythm.pattern.onsets.map { "\(Int($0 * 4) + 1)" }))
        }
    }

    @Test("A note asked for on the staff is the note drawn", arguments: allLessons)
    func playMatchesStaff(_ lesson: Lesson) {
        for step in lesson.steps {
            guard case .play(let keys) = step.task, keys.count == 1, let staff = step.staff, let clef = staff.clef,
                  let drawn = staff.notes.last else { continue }
            var pitch = clef.pitch(atStaffPosition: drawn.position)
            pitch.accidental = drawn.accidental
            #expect(keys == [pitch.midiNumber], "\(lesson.id): \(step.text)")
        }
    }

    @Test("A melody to play in order is the melody drawn", arguments: allLessons)
    func melodyMatchesStaff(_ lesson: Lesson) throws {
        for step in lesson.steps {
            guard case .playInOrder(let keys) = step.task else { continue }
            if let score = step.score {
                #expect(keys == score.moments.flatMap(\.keys), "\(lesson.id): \(step.text)")
                continue
            }
            // By ear, there's nothing drawn: what's asked is what's heard.
            guard let staff = step.staff else {
                #expect(keys == step.sound, "\(lesson.id): \(step.text)")
                continue
            }
            let clef = try #require(staff.clef)
            let drawn = staff.notes.map { note in
                var pitch = clef.pitch(atStaffPosition: note.position)
                pitch.accidental = note.accidental
                return pitch.midiNumber
            }
            #expect(keys == drawn, "\(lesson.id): \(step.text)")
        }
    }

    @Test("Keys to play together stand above each other in the music", arguments: allLessons)
    func togetherMatchesScore(_ lesson: Lesson) {
        for step in lesson.steps {
            guard case .playEach(let keys) = step.task, let score = step.score else { continue }
            #expect(score.moments.contains { Set($0.keys) == keys }, "\(lesson.id): \(step.text)")
        }
    }

    @Test("In order: repeats count, a wrong key keeps your place")
    func inOrder() {
        var state = LessonTaskState(task: .playInOrder([48, 50, 48]))
        #expect(state.task.noteCount == 3)
        #expect(state.handle(note: 50) == .wrong)
        #expect(state.handle(note: 48) == .progress)
        #expect(state.handle(note: 48) == .wrong)
        #expect(state.handle(note: 50) == .progress)
        #expect(state.progress == 2)
        #expect(state.handle(note: 48) == .solved)
        #expect(state.handle(note: 48) == .ignored)
    }

    @Test("Music for both hands: moments in order, their keys as they come, and what's asked is what's drawn")
    func moments() throws {
        var state = LessonTaskState(task: .playMoments([[48, 55], [60], [48, 55]]))
        #expect(state.handle(note: 55) == .progress)
        #expect(state.handle(note: 55) == .ignored)
        #expect(state.handle(note: 60) == .wrong)
        #expect(state.handle(note: 48) == .progress)
        #expect(state.handle(note: 60) == .progress)
        #expect(state.handle(note: 48) == .progress)
        #expect(state.handle(note: 55) == .solved)
        #expect(state.progress == state.task.noteCount)
        for step in Self.allLessons.flatMap(\.steps) {
            guard case .playMoments = step.task else { continue }
            #expect(step.task == (try #require(step.score)).task, "\(step.text)")
        }
    }

    @Test("Keyboard tasks: one right key solves play; playEach needs them all")
    func taskState() {
        var single = LessonTaskState(task: .play([60]))
        #expect(single.handle(note: 61) == .wrong)
        #expect(single.handle(note: 60) == .solved)
        #expect(single.handle(note: 60) == .ignored)

        var each = LessonTaskState(task: .playEach([36, 48, 53]))
        #expect(each.handle(note: 48) == .progress)
        #expect(each.handle(note: 48) == .ignored)
        #expect(each.handle(note: 50) == .wrong)
        #expect(each.handle(note: 36) == .progress)
        #expect(each.handle(note: 53) == .solved)
        #expect(each.isSolved)
    }

    @Test("Every lesson has a cheat sheet that fits its drawing", arguments: allLessons)
    func cheatSheet(_ lesson: Lesson) throws {
        let sheet = try #require(lesson.cheatSheet, "\(lesson.id) has no cheat sheet")
        #expect(sheet.rows.count >= 3, "\(lesson.id): a cheat sheet needs a few points")
        #expect(sheet.rows.count <= 7, "\(lesson.id): a cheat sheet should fit on one page")
        for row in sheet.rows {
            #expect(!row.term.isEmpty && !row.detail.isEmpty, "\(lesson.id): empty row")
        }
        let terms = sheet.rows.map(\.term)
        #expect(Set(terms).count == terms.count, "\(lesson.id): repeated term")
        #expect([sheet.staff != nil, sheet.keyboard != nil, sheet.rhythm != nil, sheet.groove != nil].count { $0 } <= 1, "\(lesson.id): one drawing per cheat sheet")
        if let rhythm = sheet.rhythm { checkLabels(rhythm, in: lesson) }
        for position in sheet.staff?.positions ?? [] {
            #expect((-4...12).contains(position), "\(lesson.id): position \(position) won't fit")
        }
        let keys = Array(sheet.keyboard?.highlighted ?? []) + Array(sheet.keyboard?.labels.keys ?? [:].keys)
        for key in keys {
            #expect((21...108).contains(key), "\(lesson.id): key \(key) isn't on an 88-key piano")
        }
    }

    @Test("Lesson ids are unique")
    func uniqueIDs() {
        let ids = Self.allLessons.map(\.id)
        #expect(Set(ids).count == ids.count)
    }
}

@Suite("Lesson progress")
struct LessonProgressTests {
    let lesson = NoteIdentificationLessons.theStaff

    @Test("Resumes where it was left; finishing clears the bookmark")
    func resume() {
        var progress = LessonProgress()
        #expect(progress.startStep(for: lesson) == 0)
        progress.reached(step: 4, of: lesson)
        #expect(progress.startStep(for: lesson) == 4)
        progress.complete(lesson)
        #expect(progress.completed.contains(lesson.id))
        #expect(progress.startStep(for: lesson) == 0)
    }

    @Test("A bookmark past the end (a lesson got shorter) is clamped")
    func clamp() {
        var progress = LessonProgress()
        progress.resumeStep[lesson.id] = 999
        #expect(progress.startStep(for: lesson) == lesson.steps.count - 1)
    }
}
