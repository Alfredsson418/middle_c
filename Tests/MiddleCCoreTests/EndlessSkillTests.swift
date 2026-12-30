import Foundation
import Testing
@testable import MiddleCCore

@Suite("Endless: rhythm, ear and chords")
struct EndlessSkillTests {
    private func book(_ track: EndlessTrack, _ step: Int) -> StatsBook {
        var book = StatsBook()
        book.moveEndless(track, by: step - 1)
        return book
    }

    @Test("Every step makes one thing harder, for ever, and says what", arguments: EndlessTrack.allCases)
    func steps(track: EndlessTrack) throws {
        #expect(track.news(ofStep: 1) == nil && !track.title(ofStep: 1).isEmpty)
        for step in 2...70 {
            let news = try #require(track.news(ofStep: step))
            #expect(!news.title.isEmpty && !news.tip.isEmpty)
            if let lesson = news.lesson {
                #expect(LessonTests.allLessons.contains { $0.id == lesson && $0.cheatSheet != nil }, "\(track) \(step): \(lesson)")
            }
        }
        #expect(RhythmStep(60).demand.bars > RhythmStep(30).demand.bars && EarStep(60).demand.melody > EarStep(30).demand.melody)
        #expect(ChordStep(60).demand.inARow > ChordStep(30).demand.inARow)
    }

    @Test("Each new thing comes once")
    func onlyOnce() {
        let figures = (1...40).compactMap { RhythmStep($0).change }.flatMap { change in if case .figures(let new) = change { new } else { [RhythmFigure]() } }
        #expect(Set(figures).count == figures.count && Set(figures).union([.quarter, .half, .quarterEighthTriplet, .quarterTriplet])
            == Set(RhythmFigure.allCases.filter { !$0.isCompound }))
        #expect(EarStep(40).demand.intervals.sorted() == Array(1...12) && Set(EarStep(40).demand.notes) == Set(0...12))
        for qualities in [EarStep(40).demand.qualities, ChordStep(40).demand.qualities] {
            #expect(Set(qualities) == Set(ChordQuality.allCases) && qualities.count == ChordQuality.allCases.count)
        }
    }

    // MARK: Rounds

    @Test("Short questions move the level after five: four right go on, two go back")
    func rounds() throws {
        var level = EndlessLevel()
        for _ in 0..<4 { #expect(level.record(answer: 1) == nil) }
        #expect(level.answers.count == 4 && level.introduced == 1)
        #expect(try JSONDecoder().decode(EndlessLevel.self, from: JSONEncoder().encode(level)) == level)
        #expect(level.record(answer: 0) == .up && level.step == 2 && level.answers.isEmpty)
        func round(_ answers: [Double]) -> EndlessLevel.Move? { answers.map { level.record(answer: $0) }.last! }
        #expect(round([1, 1, 1, 1, 1]) == .up && level.step == 4)
        // Three is about right; that ends the big steps too.
        #expect(round([1, 0, 1, 0, 1]) == nil && level.step == 4 && !level.isFinding)
        #expect(round([1, 1, 1, 1, 0]) == .up && level.step == 5)
        #expect(round([0, 1, 0, 1, 0]) == .down && level.step == 4 && level.furthest == 5)
        // Asking for another step starts a new round.
        level.record(answer: 0)
        level.move(by: 1)
        #expect(level.answers.isEmpty)
    }

    @Test("The skills have levels of their own, and answers from another step don't count")
    func levels() {
        var book = StatsBook()
        #expect(book.furthestEndless == 0)
        for _ in 0..<5 { book.recordEndless(.ear, step: 1, share: 1) }
        #expect(book.level(.ear).step == 2 && book.level(.chords).step == 1 && book.level(.right).step == 1 && book.furthestEndless == 2)
        book.recordEndless(.ear, step: 1, share: 1)
        #expect(book.level(.ear).answers.isEmpty)
        // A rhythm is a piece by itself.
        #expect(book.recordEndless(.rhythm, step: 1, share: 1) == .up)
        #expect(book.endlessSkills(at: 2) == 2)
    }

    @Test("Levels from when there was only reading are kept")
    func oldFile() throws {
        let book = try JSONDecoder().decode(StatsBook.self, from: Data(#"{"entries": {}, "readingLevels": {"left": {"step": 6, "furthest": 8}}}"#.utf8))
        #expect(book.level(.left).step == 6 && book.level(.left).furthest == 8 && book.level(.ear).step == 1)
        let settings = try JSONDecoder().decode(EndlessSettings.self, from: Data(#"{"track": "left"}"#.utf8))
        #expect(settings.skill == .reading && settings.current == .left)
        var ear = settings
        (ear.skill, ear.rhythmShift) = (.ear, 10)
        #expect(try JSONDecoder().decode(EndlessSettings.self, from: JSONEncoder().encode(ear)) == ear && ear.current == .ear)
    }

    // MARK: Rhythm

    @Test("Rhythms ask no more than their step, and what's new is in them", arguments: 1...40)
    func rhythms(number: Int) throws {
        let book = book(.rhythm, number), demand = RhythmStep(number).demand, change = RhythmStep(number).change
        var rng = SeededRandomNumberGenerator(seed: UInt64(number)), previous: RhythmPiece?
        for _ in 0..<25 {
            let piece = PracticeSettings().nextRhythm(stats: book, excluding: previous, using: &rng), pattern = piece.pattern
            #expect(piece.step == number && piece != previous && pattern.bars.count == demand.bars && demand.meters.contains(pattern.beatsPerBar))
            let used = Set(pattern.bars.joined())
            #expect(used.isSubset(of: demand.figures) && pattern.onsets.count >= 2)
            #expect(pattern.onsets == pattern.onsets.sorted() && pattern.onsets.allSatisfy { $0 < Double(pattern.beatCount) })
            if pattern.feel.isSwung { #expect(demand.canSwing && used.isSubset(of: RhythmLevel.offbeats.figures)) }
            switch change {
            case .figures(let new): #expect(!used.isDisjoint(with: new))
            case .meter(let beats): #expect(pattern.beatsPerBar == beats)
            case .swing: #expect(pattern.feel == .swing)
            default: break
            }
            previous = piece
        }
    }

    @Test("A triplet is three even notes in a beat")
    func triplet() throws {
        let pattern = try #require(RhythmPattern(beatsPerBar: 4, bars: [[.quarter, .eighthTriplet, .half]]))
        #expect(pattern.onsets.count == 5 && zip(pattern.onsets, [0, 1, 4.0 / 3, 5.0 / 3, 2]).allSatisfy { abs($0 - $1) < 1e-9 })
        #expect(RhythmFigure.eighthTriplet.beats == 1 && !RhythmFigure.eighthTriplet.hasOffbeat)
        #expect(RhythmFigure.eighthTriplet.beams.count == 1 && RhythmSettings().generator.choices.contains(.eighthTriplet) == false)
    }

    @Test("What's on time counts whole, what's off half, and extra notes take away")
    func rhythmShare() throws {
        let pattern = try #require(RhythmPattern(beatsPerBar: 4, bars: [[.quarter, .quarter, .half]])), grid = BeatGrid(start: .now, bpm: 60)
        func share(_ beats: [Double]) -> Double {
            var run = RhythmRun(pattern: pattern, grid: grid, tolerance: .milliseconds(60), calibration: .zero)
            for beat in beats { run.handle(noteOnAt: grid.time(ofBeat: beat), key: 60) }
            run.advance(to: grid.time(ofBeat: 5))
            return run.share
        }
        #expect(share([0, 1, 2]) == 1)
        #expect(abs(share([0, 1.1, 2]) - 2.5 / 3) < 1e-9 && abs(share([0, 1]) - 2.0 / 3) < 1e-9)
        #expect(share([0, 0.5, 1, 1.5, 2]) < 0.4)
    }

    @Test("The tempo is the step's own, with what the player adds")
    func tempo() {
        var settings = EndlessSettings()
        #expect(settings.bpm(RhythmStep(1)) == 60 && settings.bpm(RhythmStep(30)) > 80)
        settings.setBPM(70, at: RhythmStep(1))
        #expect(settings.rhythmShift == 10 && settings.tempoShift == 0 && settings.bpm(RhythmStep(1)) == 70)
    }

    // MARK: Ear

    @Test("What's heard asks no more than its step", arguments: 1...45)
    func ears(number: Int) throws {
        let book = book(.ear, number), demand = EarStep(number).demand, change = EarStep(number).change
        var rng = SeededRandomNumberGenerator(seed: UInt64(number)), previous: EarItem?, hasNew = false
        for _ in 0..<80 {
            let item = PracticeSettings().nextEar(stats: book, excluding: previous, using: &rng), notes = item.sound.notes
            #expect(item.step == number && item != previous && notes.allSatisfy { (43...90).contains($0) })
            switch item.sound.sound {
            case .note: #expect(demand.notes.contains(notes[0] - 60) && item.givenNote == nil)
            case .interval(let size, let direction): #expect(demand.intervals.contains(size) && demand.directions.contains(direction))
            case .chord(let quality): #expect(demand.qualities.contains(quality))
            case .melody:
                #expect(notes.count <= demand.melody && notes.count >= 3 && zip(notes, notes.dropFirst()).allSatisfy { $0 != $1 })
                #expect(notes.allSatisfy { (0...12).contains($0 - item.home) })
                #expect(item.home == 60 ? item.givenNote == nil : demand.hasOtherKeys && item.givenNote == item.home)
                let outside = notes.filter { ![0, 2, 4, 5, 7, 9, 11, 12].contains($0 - item.home) }
                #expect(outside.count <= (demand.hasOutsideNotes ? 1 : 0))
                #expect(item.results(played: [], tempo: nil, isCorrect: true).map(\.key)
                    == [item.home == 60 && notes.count <= 6 ? "playBack:melody-\(notes.count)" : "endless:melody"])
            }
            switch (change, item.sound.sound) {
            case (.notes(let new), .note): hasNew = hasNew || new.contains(notes[0] - 60)
            case (.intervals(let new), .interval(let size, _)): hasNew = hasNew || new.contains(size)
            case (.downwards, .interval(_, .down)): hasNew = true
            case (.chords(let new), .chord(let quality)): hasNew = hasNew || new.contains(quality)
            case (.melody(let length), .melody): hasNew = hasNew || notes.count == length
            case (.leap(let leap), .melody): hasNew = hasNew || zip(notes, notes.dropFirst()).contains { abs($0 - $1) > leap }
            case (.otherKeys, .melody): hasNew = hasNew || item.home != 60
            case (.outsideNotes, .melody): hasNew = hasNew || notes.contains { ![0, 2, 4, 5, 7, 9, 11, 12].contains($0 - item.home) }
            case (.busier, _), (nil, _): hasNew = true
            default: break
            }
            previous = item
        }
        #expect(hasNew)
    }

    @Test("A melody counts for the part that was found at once; one note or chord is right or not")
    func earShare() {
        let melody = EarItem(step: 1, sound: PlayBackItem(midi: 60, octaveMatters: false, sound: .melody([60, 62, 64, 62])))
        #expect(melody.share(isCorrect: true, mistakes: 0) == 1 && melody.share(isCorrect: false, mistakes: 1) == 0.75 && melody.share(isCorrect: false, mistakes: 9) == 0)
        #expect(EarItem(step: 1, sound: PlayBackItem(midi: 60, octaveMatters: false)).share(isCorrect: false, mistakes: 1) == 0)
        #expect(EarItem(step: 1, sound: PlayBackItem(midi: 60, octaveMatters: false, sound: .chord(.minor))).share(isCorrect: false, mistakes: 1) == 0)
    }

    // MARK: Chords

    @Test("Chords ask no more than their step, and rows stay in a key", arguments: 1...40)
    func chords(number: Int) throws {
        let book = book(.chords, number), demand = ChordStep(number).demand, change = ChordStep(number).change
        var rng = SeededRandomNumberGenerator(seed: UInt64(number)), previous: ChordRowItem?, hasNew = false
        for _ in 0..<80 {
            let item = PracticeSettings().nextChords(stats: book, excluding: previous, using: &rng)
            #expect(item.step == number && item != previous && item.chords.count <= demand.inARow)
            for chord in item.chords {
                #expect(demand.qualities.contains(chord.chord.quality) && demand.roots.contains(chord.chord.root.letter) && chord.inversion <= demand.inversion)
                #expect(demand.hasBlackRoots || chord.chord.root.accidental == .natural)
                if let clef = chord.clef { #expect(demand.clefs.contains(clef)) }
            }
            if item.isRow {
                #expect(zip(item.chords, item.chords.dropFirst()).allSatisfy { $0 != $1 } && item.statsKey == "endless:row")
                if item.chords.count > 2 { #expect(item.chords.first == item.chords.last) }
                // Every note belongs to the key of the first chord.
                let home = item.chords[0].chord
                #expect(home.quality == .major)
                let tonic = item.chords[0].pitch.midiNumber % 12, scale = Set([0, 2, 4, 5, 7, 9, 11].map { (tonic + $0) % 12 })
                #expect(item.chords.flatMap(\.pitches).allSatisfy { scale.contains($0.midiNumber % 12) })
            }
            let first = item.chords[0]
            switch change {
            case .chords(let new): hasNew = hasNew || item.chords.contains { new.contains($0.chord.quality) }
            case .written(let clef): hasNew = hasNew || first.clef == clef
            case .inversion(let inversion): hasNew = hasNew || first.inversion == inversion
            case .inARow(let count): hasNew = hasNew || item.chords.count == count
            case .blackKeys: hasNew = hasNew || first.chord.root.accidental != .natural
            case .roots: hasNew = hasNew || ![.c, .f, .g].contains(first.chord.root.letter)
            case .busier, nil: hasNew = true
            }
            previous = item
        }
        #expect(hasNew)
    }

    @Test("A row is played chord by chord, and says which chord a missed one is")
    func row() throws {
        let c = SpelledChord(root: PitchName("C")!, quality: .major), g = SpelledChord(root: PitchName("G")!, quality: .major)
        let item = ChordRowItem(step: 2, chords: [c, g].compactMap { ChordSettings.symbolItem($0, inversion: 0) })
        var judge = AnswerJudge(item.expectation(acceptAnyOctave: true))
        for key in [60, 64, 67, 65, 67, 71, 74] { _ = judge.handle(noteOn: key) }
        #expect(judge.isFinished && judge.mistakes == 1)
        #expect(item.share(isCorrect: false, mistakes: 1) == 0.5)
        #expect(item.hint(Miss(notes: [65], count: 1, position: 1)) == "That was F. G is G B D.")
        #expect(!item.isSearchable && ChordRowItem(step: 1, chords: [item.chords[0]]).isSearchable)
        #expect(ChordRowItem(step: 1, chords: [item.chords[0]]).statsKey == item.chords[0].statsKey)
    }

    @Test("Ten steps in all four skills")
    func allRounder() {
        #expect(Milestone.all.contains { $0.id == "endlessAll" })
        var book = StatsBook()
        func furthest(_ track: EndlessTrack) { while book.level(track).furthest < 10 { book.recordEndless(track, step: book.level(track).step, share: 1) } }
        for track in [EndlessTrack.right, .left, .rhythm, .ear] { furthest(track) }
        #expect(book.endlessSkills(at: 10) == 3)
        furthest(.chords)
        #expect(book.endlessSkills(at: 10) == 4)
    }
}
