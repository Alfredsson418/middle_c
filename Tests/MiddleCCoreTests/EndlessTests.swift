import Foundation
import Testing
@testable import MiddleCCore

@Suite("Endless")
struct EndlessTests {
    private func item(_ track: ReadingTrack, _ step: Int, seed: UInt64) -> ReadingItem {
        var rng = SeededRandomNumberGenerator(seed: seed)
        let step = ReadingStep(step, track: track)
        return ReadingComposer(step: step, track: track, stats: StatsBook()).piece(focus: step.change, news: [], using: &rng)
    }

    @Test("Every step adds one thing, and it never stops", arguments: ReadingTrack.allCases)
    func steps(track: ReadingTrack) {
        #expect(ReadingStep(1, track: track).change == nil && ReadingStep(0, track: track).number == 1)
        var before = ReadingStep(1, track: track).demand
        for number in 2...120 {
            let step = ReadingStep(number, track: track)
            #expect(step.change != nil && !step.change!.title.isEmpty && !step.change!.tip.isEmpty)
            var expected = before
            step.change!.apply(to: &expected)
            #expect(step.demand == expected)
            #expect(step.demand.bars >= before.bars && step.demand.range >= before.range && step.demand.leap >= before.leap && step.demand.signs >= before.signs)
            before = step.demand
        }
        let last = ReadingStep(ReadingStep.newCount(track), track: track).demand
        #expect(last.signs == 7 && last.leap == 7 && last.hasSixEight && last.hasTriplets && last.hasAccidentals && last.rhythm == .sixteenths)
        #expect(track != .both || Set(last.accompaniments) == Set(ReadingAccompaniment.allCases))
        #expect(ReadingStep(200, track: track).demand.bars > 60)
    }

    @Test("Lessons to look at exist")
    func lessons() {
        let ids = Set(LessonTests.allLessons.map(\.id))
        for track in ReadingTrack.allCases {
            for number in 2...60 { if let lesson = ReadingStep(number, track: track).change?.lesson { #expect(ids.contains(lesson), "\(lesson)") } }
        }
    }

    @Test("Pieces keep to their step: full bars, the range, the jumps, the key, and home at the end", arguments: ReadingTrack.allCases)
    func pieces(track: ReadingTrack) {
        for number in Array(1...ReadingStep.newCount(track)) + [50] {
            let step = ReadingStep(number, track: track), demand = step.demand
            for seed in 0..<12 {
                let item = item(track, number, seed: UInt64(seed)), score = item.score, name = "\(track) \(number) seed \(seed)"
                #expect(score.barCount == demand.bars && abs(score.key.fifths) <= demand.signs && score.clefs == track.clefs, "\(name)")
                for staff in score.clefs.indices {
                    let events = score.events.filter { $0.staff == staff }
                    var at = 0
                    for event in events {
                        #expect(event.start == at, "\(name): no gaps")
                        at += event.symbol.ticks
                        #expect(event.notes.map(\.pitch.midiNumber) == event.notes.map(\.pitch.midiNumber).sorted(), "\(name)")
                    }
                    #expect(at == score.barLines.last, "\(name): full bars")
                    let clef = score.clefs[staff], line = events.compactMap { $0.notes.last?.pitch }
                    if track != .both {
                        #expect(events.allSatisfy { $0.notes.allSatisfy { demand.range.notes(clef).contains($0.pitch) } }, "\(name): range")
                        #expect(zip(line, line.dropFirst()).allSatisfy { abs($0.diatonicIndex - $1.diatonicIndex) <= demand.leap }, "\(name): jumps")
                        #expect(line.last?.letter == score.key.majorTonic.letter, "\(name): ends at home")
                    }
                    #expect(events.allSatisfy { !$0.notes.isEmpty || $0.isRest } && line.count >= 2, "\(name)")
                    #expect(demand.hasAccidentals || events.allSatisfy { $0.notes.allSatisfy { $0.sign == nil } }, "\(name)")
                    #expect(demand.hasTriplets || !events.contains(where: \.symbol.isTriplet), "\(name)")
                    #expect(line.allSatisfy { (28...96).contains($0.midiNumber) }, "\(name)")
                }
                // Neither hand wants a key the other has.
                if track == .both {
                    let upper = score.events.filter { $0.staff == 0 }.flatMap(\.notes).map(\.pitch.midiNumber), lower = score.events.filter { $0.staff == 1 }.flatMap(\.notes).map(\.pitch.midiNumber)
                    #expect(upper.min()! > lower.max()!, "\(name): hands apart")
                }
                #expect(item.timedNoteCount >= 2 * demand.bars, "\(name): enough notes")
                #expect(item.pitches.map(\.midiNumber) == item.passage.moments.flatMap(\.keys))
            }
        }
    }

    @Test("What's new is in the piece")
    func focus() {
        for seed in 0..<10 as Range<UInt64> {
            func first(_ change: ReadingChange, _ track: ReadingTrack) -> ReadingItem {
                item(track, (2...40).first { ReadingStep($0, track: track).change == change }!, seed: seed)
            }
            #expect(first(.threeBeats, .right).score.beatsPerBar == 3 && first(.sixEight, .left).score.beatUnit == 8)
            #expect(first(.triplets, .right).score.events.contains { $0.symbol.isTriplet })
            #expect(first(.accidentals, .left).score.events.contains { $0.notes.contains { $0.sign != nil } })
            #expect(first(.rhythm(.sixteenths), .both).score.events.contains { $0.symbol.value == .sixteenth })
            #expect(first(.together(3), .right).score.events.contains { $0.notes.count == 3 })
            #expect(first(.accompaniment(.triads), .both).score.events.contains { $0.staff == 1 && $0.notes.count == 3 })
            #expect(abs(first(.signs(2), .right).score.key.fifths) == 2)
        }
    }

    @Test("A sign counts for the rest of its bar, and a natural takes it back")
    func signs() {
        for seed in 0..<40 as Range<UInt64> {
            let score = item(.right, 14, seed: seed).score
            var now: [[Int]: Accidental] = [:]
            for event in score.events {
                for note in event.notes {
                    let place = [score.bar(of: event), note.pitch.diatonicIndex]
                    let expected = now[place] ?? score.key.accidental(for: note.pitch.letter)
                    #expect((note.sign == nil) == (note.pitch.accidental == expected))
                    now[place] = note.pitch.accidental
                }
            }
        }
    }

    @Test("The level finds its place quickly, then follows two in a row; the furthest stays")
    func level() throws {
        var level = ReadingLevel()
        for _ in 0..<4 { #expect(level.record(share: 1) == .up) }
        #expect(level.step == 12 && level.isFinding)
        #expect(level.record(share: 0.5) == .down)
        #expect(level.step == 10 && level.furthest == 12 && !level.isFinding)
        #expect(level.record(share: 0.95) == nil && level.record(share: 0.95) == .up && level.step == 11)
        // In between nothing moves, and starts the count again.
        #expect(level.record(share: 0.95) == nil && level.record(share: 0.8) == nil && level.record(share: 0.95) == nil && level.step == 11)
        #expect(level.record(share: 0.3) == nil && level.record(share: 0.3) == .down && level.step == 10 && level.furthest == 12)
        level.move(by: -40)
        #expect(level.step == 1 && level.furthest == 12 && level.record(share: 0) == nil && level.record(share: 0) == nil && level.step == 1)
        // Choosing a harder step isn't having got there; playing well there is.
        level.move(by: 29)
        #expect(level.step == 30 && level.furthest == 12 && level.record(share: 0.8) == nil && level.furthest == 12)
        level.record(share: 1)
        #expect(level.furthest == 30)
        #expect(try JSONDecoder().decode(ReadingLevel.self, from: JSONEncoder().encode(level)) == level)
        #expect(try JSONDecoder().decode(ReadingLevel.self, from: Data(#"{"step": -4, "stride": 90}"#.utf8)).step == 1)
    }

    @Test("News are what was skipped too, once each")
    func news() {
        #expect(ReadingStep.news(after: 1, through: 1, track: .right).isEmpty)
        #expect(ReadingStep.news(after: 3, through: 6, track: .right) == [.rhythm(.eighths), .leap(3), .signs(1)])
        #expect(ReadingStep.news(after: 5, through: 12, track: .right).filter { if case .signs = $0 { true } else { false } } == [.signs(2)])
        var book = StatsBook(), settings = PracticeSettings(), rng = SeededRandomNumberGenerator(seed: 2)
        settings.endless.track = .both
        let first = settings.nextReading(stats: book, excluding: nil, using: &rng)
        #expect(first.news.isEmpty && first.step == 1 && first.track == .both)
        book.recordReading(first, share: 1)
        let second = settings.nextReading(stats: book, excluding: first, using: &rng)
        #expect(second.news == [.bars(4)] && second != first)
        // An old piece doesn't move the level.
        #expect(book.recordReading(first, share: 1) == nil && book.readingLevel(.both).step == 2 && book.readingLevel(.right).step == 1)
    }

    @Test("Two bars at a time go into Sight-Reading Phrases, and the piece into Endless")
    func stats() throws {
        let item = item(.right, 4, seed: 3)
        let keys = item.passage.moments.flatMap(\.keys)
        #expect(item.share(played: keys) == 1 && item.results(played: keys, tempo: nil, isCorrect: true).map(\.isCorrect) == [true, true])
        // A wrong key first.
        let slipped = [keys[0] + 1] + keys
        #expect(item.results(played: slipped, tempo: nil, isCorrect: false).map(\.isCorrect) == [false, true])
        #expect(abs(item.share(played: slipped) - (1 - 1 / Double(keys.count))) < 1e-9)
        var book = StatsBook()
        book.record(item, isCorrect: false, responseTime: .seconds(20), played: slipped, at: .now)
        #expect(book.entries.keys.sorted() == [item.statsKey] && item.statsKey.hasPrefix("sightReading:treble-"))
        #expect(book.entries[item.statsKey]?.attempts == 2 && book.entries[item.statsKey]?.correct == 1)
        #expect(book.history.lastDay(ofMode: "endless") != nil && book.history.lastDay(ofMode: "sightReading") == nil)
        book.recordReading(ReadingItem(track: .right, step: 1, score: item.score), share: 1)
        #expect(try JSONDecoder().decode(StatsBook.self, from: JSONEncoder().encode(book)).readingLevel(.right).step == 2)
    }

    @Test("The tempo is the step's, with the player's own shift")
    func tempo() throws {
        var settings = EndlessSettings()
        let first = ReadingStep(1, track: .right), later = ReadingStep(21, track: .right)
        #expect(settings.tempo(first).bpm == 60 && settings.tempo(later).bpm == 80)
        var tempo = settings.tempo(later)
        (tempo.bpm, tempo.isOn) = (70, true)
        settings.setTempo(tempo, at: later)
        #expect(settings.isInTime && settings.tempo(first).bpm == 50)
        #expect(try JSONDecoder().decode(EndlessSettings.self, from: JSONEncoder().encode(settings)) == settings)
    }
}
